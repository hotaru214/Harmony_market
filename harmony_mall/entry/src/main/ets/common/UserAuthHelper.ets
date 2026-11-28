import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CommonConstants } from './CommonConstants';

export interface UserAuthCheckResult {
  supported: boolean;
  authType?: userAuth.UserAuthType;
  label: string;
}

export interface UserAuthOutcome {
  verified: boolean;
  usedFallback: boolean;
  message: string;
}

export class UserAuthHelper {
  static detectAvailableAuth(): UserAuthCheckResult {
    const candidates: userAuth.UserAuthType[] = [
      userAuth.UserAuthType.FINGERPRINT,
      userAuth.UserAuthType.FACE,
      userAuth.UserAuthType.PIN
    ];
    const labels: string[] = ['指纹认证', '人脸认证', '锁屏口令认证'];

    for (let i = 0; i < candidates.length; i++) {
      try {
        userAuth.getAvailableStatus(candidates[i], userAuth.AuthTrustLevel.ATL1);
        return {
          supported: true,
          authType: candidates[i],
          label: labels[i]
        };
      } catch (err) {
        const bizErr = err as BusinessError;
        hilog.info(
          0x0001,
          CommonConstants.TAG,
          'Auth type %{public}s unavailable: %{public}d %{public}s',
          labels[i],
          bizErr.code,
          bizErr.message
        );
      }
    }
    return {
      supported: false,
      label: '设备未配置锁屏密码或生物特征'
    };
  }

  static authenticate(title: string): Promise<UserAuthOutcome> {
    const check = UserAuthHelper.detectAvailableAuth();
    if (!check.supported || check.authType === undefined) {
      const fallback: UserAuthOutcome = {
        verified: false,
        usedFallback: true,
        message: '当前设备或模拟器未启用锁屏密码/生物识别，请使用应用内安全确认完成验证。'
      };
      return Promise.resolve(fallback);
    }

    const authType = check.authType;
    return new Promise<UserAuthOutcome>((resolve) => {
      try {
        const authParam: userAuth.AuthParam = {
          challenge: new Uint8Array([49, 50, 51, 52, 53, 54]),
          authType: [authType],
          authTrustLevel: userAuth.AuthTrustLevel.ATL1
        };
        const widgetParam: userAuth.WidgetParam = {
          title: title
        };
        const instance = userAuth.getUserAuthInstance(authParam, widgetParam);
        instance.on('result', {
          onResult(result: userAuth.UserAuthResult) {
            if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
              resolve({
                verified: true,
                usedFallback: false,
                message: `${check.label}通过`
              });
            } else {
              resolve({
                verified: false,
                usedFallback: false,
                message: `身份认证未通过 (错误码: ${result.result})`
              });
            }
          }
        });
        instance.start();
      } catch (err) {
        const bizErr = err as BusinessError;
        hilog.error(0x0001, CommonConstants.TAG, 'UserAuth start error: %{public}d %{public}s', bizErr.code, bizErr.message);
        resolve({
          verified: false,
          usedFallback: true,
          message: '系统认证组件暂不可用，已切换为应用内安全确认。'
        });
      }
    });
  }
}
