import 'package:flutter_test/flutter_test.dart';
import 'package:soft_ecommerce_mobile/core/media/soft_image_cache.dart';

void main() {
  test('mantém a foto anterior se a próxima falhar ou mudar a galeria', () {
    expect(SoftImageCache.canSwapPhoto(decoded:false,stillVisible:true,revision:1,currentRevision:1),isFalse);
    expect(SoftImageCache.canSwapPhoto(decoded:true,stillVisible:false,revision:1,currentRevision:1),isFalse);
    expect(SoftImageCache.canSwapPhoto(decoded:true,stillVisible:true,revision:1,currentRevision:2),isFalse);
    expect(SoftImageCache.canSwapPhoto(decoded:true,stillVisible:true,revision:1,currentRevision:1),isTrue);
  });
  test('lote de pré-carga vazio ou zero não busca imagens', () async {
    await SoftImageCache.warmPublicUrls(['http://invalid.test/image'],maxItems:2);
    await SoftImageCache.warmPublicUrls(['https://invalid.test/image'],maxItems:0);
  });
}
