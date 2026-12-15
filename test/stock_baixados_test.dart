import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:binfae_desktop/models/item.dart';
import 'package:binfae_desktop/providers/stock_provider.dart';
import 'package:binfae_desktop/services/api_service.dart';
import 'package:binfae_desktop/services/storage_service.dart';

ItemModel _item(int id, String status) =>
    ItemModel.fromJson({'id': id, 'nome': 'Item $id', 'status': status});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Materiais baixados (excluídos com histórico)', () {
    late StorageService storage;
    late StockProvider stock;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      storage = StorageService();
      stock = StockProvider(ApiService(), storage);
      // Simula o retorno de GET /stock/items após excluir o item 2,
      // que recebeu baixa patrimonial (status BAIXADO) no backend.
      await storage.persistDatabase(items: [
        _item(1, 'DISPONIVEL'),
        _item(2, 'BAIXADO'),
        _item(3, 'EM_MANUTENCAO'),
      ]);
    });

    test('não aparecem no inventário ativo', () {
      expect(stock.allItems.map((i) => i.id), [1, 3]);
      expect(stock.items.map((i) => i.id), [1, 3]);
      expect(stock.filteredItems.map((i) => i.id), [1, 3]);
      expect(stock.metrics.total, 2);
      expect(stock.findItemByCode('2'), isNull);
    });

    test('continuam acessíveis pelo filtro BAIXADO e para o histórico', () {
      stock.setStatus('BAIXADO');
      expect(stock.filteredItems.map((i) => i.id), [2]);
      expect(stock.allItemsIncludingBaixados.map((i) => i.id), [1, 2, 3]);
    });

    test('a lista ativa acompanha novas sincronizações', () async {
      expect(stock.allItems.length, 2);
      await storage.persistDatabase(items: [_item(1, 'BAIXADO'), _item(4, 'DISPONIVEL')]);
      expect(stock.allItems.map((i) => i.id), [4]);
    });
  });
}
