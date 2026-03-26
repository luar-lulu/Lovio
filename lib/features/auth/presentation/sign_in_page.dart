import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/config/env.dart';
import '../../../core/widgets/sweet_card.dart';
import '../../../core/widgets/sweet_scaffold.dart';
import '../../../shared/providers/app_providers.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _emailController = TextEditingController();
  bool _submitting = false;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = ref.watch(supabaseClientProvider);
    final session = ref.watch(currentSessionProvider);

    return SweetScaffold(
      title: '来贴贴登录',
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SweetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Env.hasSupabase
                      ? '输入邮箱就能收到登录小魔法链接（或验证码）啦，点一下就能进来~'
                      : '还没连上 Supabase 呢，先配置 SUPABASE_URL 和 SUPABASE_ANON_KEY 才能用真实登录哦。',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: '邮箱',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: !Env.hasSupabase || _submitting
                        ? null
                        : () => _signIn(client),
                    child: Text(_submitting ? '发送中...' : '发送登录链接'),
                  ),
                ),
                if (session != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () async {
                        await client?.auth.signOut();
                        setState(() {
                          _message = '已退出登录，下次再来贴贴~';
                        });
                      },
                      child: const Text('退出登录'),
                    ),
                  ),
                ],
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signIn(SupabaseClient? client) async {
    final email = _emailController.text.trim();
    if (client == null || email.isEmpty) {
      setState(() {
        _message = '邮箱格式不太对，检查一下再试试呀。';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _message = null;
    });

    try {
      await client.auth.signInWithOtp(email: email);
      setState(() {
        _message = '发送成功～快去邮箱查收登录链接/验证码吧。';
      });
    } on AuthException catch (error) {
      setState(() {
        _message = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }
}
