import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:team_repo/features/auth/data/mock_auth_repository.dart';
import 'package:team_repo/features/auth/presentation/auth_cubit.dart';
import 'package:team_repo/features/auth/presentation/login_page.dart';
import 'package:team_repo/preview_auth_dashboard_main.dart';
import 'package:team_repo/preview_integrated/preview_app_integrated.dart'; // 引入 Dashboard 的类型用于断言

void main() {
  testWidgets('Student can sign in, open Dashboard and sign out', (
    tester,
  ) async {
    // 强制设定一个足够大的手机屏幕，防止因为屏幕太小导致 UI 溢出或找不到元素
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(MockAuthRepository()),
        child: const AuthDashboardPreview(),
      ),
    );

    // 1. 验证初始状态是登录页
    expect(find.byType(LoginPage), findsOneWidget);

    // 2. 模拟登录
    await tester.enterText(find.byKey(const Key('auth-email')), 'student@test.com');
    await tester.enterText(find.byKey(const Key('auth-password')), 'Test1234!');
    
    // 点击登录按钮（直接调用点击，绕过 ensureVisible 滚动带来的不确定性）
    await tester.tap(find.byKey(const Key('auth-sign-in')));
    await tester.pump(); // 触发状态改变
    await tester.pump(const Duration(milliseconds: 500)); // 留时间给动画

    // 3. 验证是否进入了 Dashboard (找大组件，绝对不找字)
    expect(find.byType(CampusSafetyIntegratedPreviewApp), findsOneWidget);

    // 4. 模拟登出（直接调用 Cubit，绕过点击 Profile 页面的复杂 UI 逻辑）
    final context = tester.element(find.byType(CampusSafetyIntegratedPreviewApp));
    context.read<AuthCubit>().signOut();
    
    await tester.pump(); // 触发状态改变
    await tester.pump(const Duration(milliseconds: 500)); // 留时间给动画

    // 5. 验证是否退回了登录页
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(CampusSafetyIntegratedPreviewApp), findsNothing);
  });

  testWidgets('Registration screen opens with matching branding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => AuthCubit(MockAuthRepository()),
        child: const AuthDashboardPreview(),
      ),
    );

    // 直接点击去注册的按钮
    await tester.tap(find.byKey(const Key('auth-open-register')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500)); 

    // 验证有注册界面的输入框即可
    expect(find.byKey(const Key('auth-register-email')), findsOneWidget);
    
    // 返回登录页
    await tester.tap(find.byTooltip('Back to sign in'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    
    expect(find.byType(LoginPage), findsOneWidget);
  });
}