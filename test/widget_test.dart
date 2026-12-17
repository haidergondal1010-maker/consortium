import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:consortium/main.dart';

void main() {
  testWidgets('Consortium displays the sign-in screen', (tester) async {
    await tester.pumpWidget(const ConsortiumApp());

    expect(find.text('CONSORTIUM'), findsOneWidget);
    expect(find.text('Academic Collaboration Platform'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in with your university account.'), findsOneWidget);
  });
}
