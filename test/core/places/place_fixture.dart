import 'package:traviato/core/places/place_index.dart';

/// A tiny list in the bundle's format.
const placeFixtureTsv = '''
v\t3
C\tEE\tEstonia\tЭстония\tRepublic of Estonia
C\tGB\tUnited Kingdom\tВеликобритания\tEngland|Англия|UK
C\tUS\tUnited States\tСША\tUSA
C\tGE\tGeorgia\tГрузия\t
P\tGB\tLondon\tЛондон\t\t51.509\t-0.126\t8961989
P\tEE\tTallinn\tТаллин\t\t59.437\t24.754\t394024
P\tUS\tWorcester\tВустер\t\t42.263\t-71.802\t185000
P\tGB\tWorcester\tВустер\t\t52.189\t-2.220\t101659
P\tUS\tLondon\t\t\t37.129\t-84.083\t8000
P\tCH\tZurich\tЦюрих\tZürich\t47.367\t8.550\t341730
P\tEE\tTartu\tТарту\t\t58.381\t26.723\t91407
P\tUS\tAtlanta\tАтланта\t\t33.749\t-84.388\t498715
''';

/// [placeFixtureTsv] parsed — tests override `placeIndexProvider` with it.
PlaceIndex testPlaceIndex() => PlaceIndex.parse(placeFixtureTsv);
