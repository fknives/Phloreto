import 'package:flutter/material.dart';
import 'package:phloreto_ui/phloreto_ui.dart';

const mockFace1 = 'assets/mock/Fatal_Error_2020.face1.jpg';
const mockFace2 = 'assets/mock/Fatal_Error_2020.face2.jpg';
const mockFace3 = 'assets/mock/Fatal_Error_2020.face3.jpg';

class MockImageResolver implements ImageResolver {
  const MockImageResolver();

  @override
  ImageProvider resolve(String relativePath) {
    final name = relativePath.split('/').last;
    return AssetImage('assets/mock/$name');
  }
}
