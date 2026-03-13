import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;

class LinkMetadata {
  final String? title;
  final String? description;
  final String? thumbnailUrl;
  final String? domain;
  final bool isImage;

  LinkMetadata({
    this.title,
    this.description,
    this.thumbnailUrl,
    this.domain,
    this.isImage = false,
  });
}

class MetadataService {
  static const Duration _timeout = Duration(seconds: 10);

  // URL에서 메타데이터 추출
  Future<LinkMetadata> fetchMetadata(String url) async {
    try {
      final uri = Uri.parse(url);
      final domain = uri.host.replaceFirst('www.', '');
      
      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'Mozilla/5.0 (compatible; Linkdrop/1.0)',
        },
      ).timeout(_timeout);

      if (response.statusCode != 200) {
        return LinkMetadata(
          title: domain,
          domain: domain,
        );
      }

      final document = html_parser.parse(response.body);
      
      // 제목 추출
      String? title;
      
      // Open Graph 제목
      final ogTitle = document.querySelector('meta[property="og:title"]');
      if (ogTitle != null) {
        title = ogTitle.attributes['content'];
      }
      
      // Twitter 제목
      if (title == null || title.isEmpty) {
        final twitterTitle = document.querySelector('meta[name="twitter:title"]');
        if (twitterTitle != null) {
          title = twitterTitle.attributes['content'];
        }
      }
      
      // 일반 title 태그
      if (title == null || title.isEmpty) {
        final titleTag = document.querySelector('title');
        if (titleTag != null) {
          title = titleTag.text;
        }
      }
      
      // 설명 추출
      String? description;
      
      // Open Graph 설명
      final ogDescription = document.querySelector('meta[property="og:description"]');
      if (ogDescription != null) {
        description = ogDescription.attributes['content'];
      }
      
      // Twitter 설명
      if (description == null || description.isEmpty) {
        final twitterDescription = document.querySelector('meta[name="twitter:description"]');
        if (twitterDescription != null) {
          description = twitterDescription.attributes['content'];
        }
      }
      
      // 일반 description 메타태그
      if (description == null || description.isEmpty) {
        final metaDescription = document.querySelector('meta[name="description"]');
        if (metaDescription != null) {
          description = metaDescription.attributes['content'];
        }
      }
      
      // 썸네일 추출
      String? thumbnailUrl;
      
      // Open Graph 이미지
      final ogImage = document.querySelector('meta[property="og:image"]');
      if (ogImage != null) {
        thumbnailUrl = ogImage.attributes['content'];
      }
      
      // Twitter 이미지
      if (thumbnailUrl == null || thumbnailUrl.isEmpty) {
        final twitterImage = document.querySelector('meta[name="twitter:image"]');
        if (twitterImage != null) {
          thumbnailUrl = twitterImage.attributes['content'];
        }
      }
      
      // 상대 URL을 절대 URL로 변환
      if (thumbnailUrl != null && thumbnailUrl.isNotEmpty) {
        if (thumbnailUrl.startsWith('//')) {
          thumbnailUrl = 'https:$thumbnailUrl';
        } else if (thumbnailUrl.startsWith('/')) {
          thumbnailUrl = '${uri.scheme}://${uri.host}$thumbnailUrl';
        }
      }

      return LinkMetadata(
        title: title?.trim() ?? domain,
        description: description?.trim(),
        thumbnailUrl: thumbnailUrl,
        domain: domain,
      );
    } catch (e) {
      // 에러 발생 시 URL에서 도메인만 추출
      try {
        final uri = Uri.parse(url);
        final domain = uri.host.replaceFirst('www.', '');
        return LinkMetadata(
          title: domain,
          domain: domain,
        );
      } catch (_) {
        return LinkMetadata(
          title: url,
          domain: url,
        );
      }
    }
  }

  // URL에서 도메인 추출
  String extractDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceFirst('www.', '');
    } catch (_) {
      return url;
    }
  }

  // URL 유효성 검사
  bool isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (_) {
      return false;
    }
  }

  // URL 정규화 (http:// 또는 https:// 추가)
  String normalizeUrl(String url) {
    url = url.trim();
    
    // 로컬 파일 경로는 그대로 유지
    if (url.startsWith('/') || url.startsWith('file://')) {
      return url;
    }
    
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'https://$url';
    }
    return url;
  }

  // URL이 이미지인지 확인
  bool isImageUrl(String url) {
    final lowerUrl = url.toLowerCase();
    
    // 로컬 파일 경로인 경우 (https://file/// 포함)
    if (lowerUrl.startsWith('file://') || 
        lowerUrl.startsWith('https://file///') ||
        lowerUrl.contains('/var/') || 
        lowerUrl.contains('/Users/')) {
      final imageExtensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.heic', '.heif'];
      return imageExtensions.any((ext) => lowerUrl.endsWith(ext));
    }
    
    // 공유 링크 등 제외
    if (lowerUrl.contains('share.google') ||
        lowerUrl.contains('drive.google') ||
        lowerUrl.contains('youtube.com') ||
        lowerUrl.contains('youtu.be')) {
      return false;
    }
    
    // URL에서 쿼리 파라미터 제거 후 확장자 확인
    try {
      final uri = Uri.parse(url);
      final path = uri.path.toLowerCase();
      final imageExtensions = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.svg', '.bmp'];
      
      if (imageExtensions.any((ext) => path.endsWith(ext))) {
        return true;
      }
      
      // 이미지 호스팅 서비스 확인
      final imageHosts = ['i.imgur.com', 'pbs.twimg.com', 'images.unsplash.com'];
      if (imageHosts.any((host) => uri.host.contains(host))) {
        return imageExtensions.any((ext) => path.contains(ext));
      }
    } catch (_) {}
    
    return false;
  }
}
