import { ProductItem } from '../model/MallModels';

export class ListDataSource implements IDataSource {
  private dataArray: ProductItem[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.dataArray.length;
  }

  getData(index: number): ProductItem {
    return this.dataArray[index];
  }

  getAll(): ProductItem[] {
    return this.dataArray.slice();
  }

  reloadData(items: ProductItem[]): void {
    this.dataArray = items.slice();
    this.notifyDataReload();
  }

  appendData(items: ProductItem[]): void {
    if (items.length === 0) {
      return;
    }
    const startIndex = this.dataArray.length;
    for (let i = 0; i < items.length; i++) {
      this.dataArray.push(items[i]);
      this.notifyDataAdd(startIndex + i);
    }
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const idx = this.listeners.indexOf(listener);
    if (idx >= 0) {
      this.listeners.splice(idx, 1);
    }
  }

  private notifyDataReload(): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded();
    }
  }

  private notifyDataAdd(index: number): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataAdd(index);
    }
  }
}
