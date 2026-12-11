import 'package:gomingle_customer_mobile/app/app.dart';
import 'package:gomingle_customer_mobile/bootstrap.dart';
import 'package:gomingle_customer_mobile/core/config/api_environment.dart';

void main() {
  ApiEnvironment.current = ApiEnvironment.development;
  bootstrap((tc) => App(themeController: tc));
}
