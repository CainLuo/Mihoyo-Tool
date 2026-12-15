/**
 * ErrorUtil.ets — 通知服务层统一错误日志文本
 */
import { BusinessError } from '@kit.BasicServicesKit';

/** 把 catch 到的异常转成日志文本：BusinessError 带上 code，其他异常 code 记 -1 */
export function describeError(e: Object | null): string {
  const err = e as BusinessError | null;
  const code: number = err?.code ?? -1;
  const msg: string = e instanceof Error ? e.message : `${e}`;
  return `code=${code} msg=${msg}`;
}
