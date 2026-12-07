#include <cassert>
#include <cstdint>
#include <map>
#include <string>
#include <variant>
#include <vector>

#include "utils/flutter.h"
#include "utils/string.h"

int main() {
  using namespace flutter_inappwebview_plugin;
  using Strings = std::vector<std::string>;
  using Headers = std::map<std::string, std::string>;
  assert(join(Strings{}, std::string(",")).empty());
  assert(join(Strings{"one"}, ",") == "one");
  assert(join(Strings{"", "two", "three"}, ",") == ",two,three");
  assert(join(std::vector<std::wstring>{L"one", L"two"}, std::wstring(L"/")) == L"one/two");
  assert(variant_to_string(std::variant<std::string, int64_t>{int64_t{42}}) == "42");

  flutter::EncodableMap values{
      {make_fl_value("list"), make_fl_value(Strings{"one", "two"})},
      {make_fl_value("headers"), make_fl_value(Headers{{"Accept", "text/html"}})},
      {make_fl_value("null"), make_fl_value()},
  };
  const Strings fallback{"fallback"};
  const Headers header_fallback{{"Accept", "*/*"}};
  assert(get_fl_map_value<Strings>(values, "list", fallback) == Strings({"one", "two"}));
  assert(get_fl_map_value<Headers>(values, "headers", header_fallback) == Headers({{"Accept", "text/html"}}));
  assert(get_fl_map_value<Strings>(values, "missing", fallback) == fallback);
  assert(get_fl_map_value<Strings>(values, "null", fallback) == fallback);
  assert(get_fl_map_value<Headers>(values, "missing", header_fallback) == header_fallback);
  assert(get_fl_map_value<Headers>(values, "null", header_fallback) == header_fallback);
  return 0;
}
