import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import '../../core/utils/path_utils.dart';
import '../../core/utils/snackbar_utils.dart';
import '../../l10n/app_localizations.dart';

class ImageViewer extends StatelessWidget {
  final String imageUrl;
  
  const ImageViewer({
    super.key,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(CupertinoIcons.arrow_down_to_line, color: Colors.white),
            onPressed: () => _downloadImage(context),
          ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: _buildImage(),
        ),
      ),
    );
  }

  Widget _buildImage() {
    if (isLocalFilePath(imageUrl)) {
      final file = getFileFromPath(imageUrl);
      return Image.file(
        file,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 48),
                const SizedBox(height: 16),
                Text(
                  S.of(context).cannotLoadImage,
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          );
        },
      );
    } else {
      return Image.network(
        imageUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 48),
                const SizedBox(height: 16),
                Text(
                  S.of(context).cannotLoadImage,
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  Future<void> _downloadImage(BuildContext context) async {
    try {
      if (isLocalFilePath(imageUrl)) {
        final file = getFileFromPath(imageUrl);
        await Gal.putImage(file.path, album: 'Linkdrop');
      } else {
        // 네트워크 이미지: 다운로드 후 갤러리에 저장
        final response = await http
            .get(Uri.parse(imageUrl))
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception('HTTP ${response.statusCode}');
        }
        await Gal.putImageBytes(response.bodyBytes, album: 'Linkdrop');
      }

      if (context.mounted) {
        showIOSSnackBar(
          context,
          S.of(context).photoSaved,
          icon: Icons.check_circle,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showIOSSnackBar(
          context,
          S.of(context).imageSaveFailed,
          icon: Icons.error,
        );
      }
    }
  }
}
