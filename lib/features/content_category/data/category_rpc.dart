import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aura/features/content_category/domain/content_category.dart';

/// Calls [function] with `p_category` when [category] is set. If the server
/// does not have the category-aware signature yet (migration 20261214000100
/// not applied), retries once without it -- the app keeps working with the
/// old, unfiltered behaviour instead of failing.
Future<List<dynamic>> categoryRpc(
  SupabaseClient client,
  String function,
  Map<String, dynamic> params,
  ContentCategory? category,
) => categoryRpcOf<List<dynamic>>(client, function, params, category);

/// Same as [categoryRpc] for functions that return a scalar (e.g. a uuid).
Future<T> categoryRpcOf<T>(
  SupabaseClient client,
  String function,
  Map<String, dynamic> params,
  ContentCategory? category,
) async {
  if (category == null) {
    return client.rpc<T>(function, params: params);
  }
  try {
    return await client.rpc<T>(
      function,
      params: {...params, 'p_category': category.dbValue},
    );
  } on PostgrestException catch (e) {
    // PGRST202: no function with these named params; 42883: undefined function.
    if (e.code != 'PGRST202' && e.code != '42883') {
      rethrow;
    }
    return client.rpc<T>(function, params: params);
  }
}
