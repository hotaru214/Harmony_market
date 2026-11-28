import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { ApiConfig } from './ApiConfig';

export class HttpError extends Error {
  statusCode: number;

  constructor(statusCode: number, message: string) {
    super(message);
    this.statusCode = statusCode;
    this.name = 'HttpError';
  }
}

interface ErrorDetailPayload {
  detail?: string;
}

export class HttpClient {
  private static token: string = '';
  private static onUnauthorizedHandler: (() => void) | null = null;

  static setToken(token: string): void {
    HttpClient.token = token;
  }

  static getToken(): string {
    return HttpClient.token;
  }

  static setUnauthorizedHandler(handler: () => void): void {
    HttpClient.onUnauthorizedHandler = handler;
  }

  static async get<T>(path: string): Promise<T> {
    return HttpClient.request<T>(http.RequestMethod.GET, path, undefined);
  }

  static async post<T>(path: string, body?: Object): Promise<T> {
    return HttpClient.request<T>(http.RequestMethod.POST, path, body);
  }

  static async put<T>(path: string, body?: Object): Promise<T> {
    return HttpClient.request<T>(http.RequestMethod.PUT, path, body);
  }

  static async del<T>(path: string): Promise<T> {
    return HttpClient.request<T>(http.RequestMethod.DELETE, path, undefined);
  }

  private static async request<T>(method: http.RequestMethod, path: string, body?: Object): Promise<T> {
    const httpRequest = http.createHttp();
    const headers: Record<string, string> = {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    };
    if (HttpClient.token.length > 0) {
      headers['Authorization'] = `Bearer ${HttpClient.token}`;
    }

    const options: http.HttpRequestOptions = {
      method: method,
      header: headers,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 8000,
      readTimeout: 10000
    };
    if (body !== undefined) {
      options.extraData = JSON.stringify(body);
    }

    const fullUrl = `${ApiConfig.getBaseUrl()}${path}`;
    try {
      const response = await httpRequest.request(fullUrl, options);
      const code = response.responseCode;
      const rawText = typeof response.result === 'string' ? response.result : JSON.stringify(response.result);

      if (code >= 200 && code < 300) {
        if (!rawText || rawText.trim().length === 0) {
          return JSON.parse('{}') as T;
        }
        return JSON.parse(rawText) as T;
      }

      let detail = `请求失败 (${code})`;
      try {
        const errObj = JSON.parse(rawText) as ErrorDetailPayload;
        if (errObj.detail && errObj.detail.length > 0) {
          detail = errObj.detail;
        }
      } catch (parseErr) {
        // Keep default detail message
      }

      if (code === 401 && HttpClient.onUnauthorizedHandler !== null) {
        HttpClient.onUnauthorizedHandler();
      }
      throw new HttpError(code, detail);
    } catch (err) {
      if (err instanceof HttpError) {
        throw err;
      }
      const bizErr = err as BusinessError;
      const msg = bizErr.message && bizErr.message.length > 0 ? bizErr.message : '网络连接失败，请检查后端服务是否启动';
      throw new HttpError(0, msg);
    } finally {
      httpRequest.destroy();
    }
  }
}
