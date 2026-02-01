import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as html_parser;

class LinkMetadata {
  final String? title;
  final String? description;
  final String? thumbnailUrl;
  final String? domain;

  LinkMetadata({
    this.title,
    this.description,
    this.thumbnailUrl,
    this.domain,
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
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'https://$url';
    }
    return url;
  }
}
