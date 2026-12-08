(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HartBurstFrameCycle
 * 类型 (Type)           : FUNCTION（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信·协议·数据格式（HART 现场仪表协议（短帧/长帧））
 * 功能 (Function)       :
 *   HART 突发模式（burst mode）帧周期与超时判定：突发模式下变送器按配置
 *   周期主动发主变量帧，主机只收不发。周期常见 0.5/1/2 s；本件由周期与
 *   已过时间给出"是否到期待帧"与"超时倍数"，超时 3 个周期即判链路断。

 * 溯源 (Origin)         : 道莅自研 · 依据 HART 突发模式更新周期约定（HCF_SPEC 突发模式配置，常见 0.5/1/2 s）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 BYTE/INT/DINT/REAL/BOOL
 * 接口约定 (Contract)   : 周期 s、已过时间 s、允许丢失周期数
 * 轮次 (Round)          : AUTHOR-R157 ｜ 版本 (Version) : 1.0.0
 *==============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rPeriodSec : REAL                  ｜ 配置的突发周期 [s]
// [IN  ] rElapsedSec: REAL                  ｜ 自上一帧起已过时间 [s]
// [IN  ] nMissAllow  : INT                   ｜ 允许连续丢失周期数（常 3）
// [OUT ] bFrameDue   : BOOL                  ｜ TRUE = 已到期该收到
// [OUT ] rUntilDueSec: REAL                  ｜ 距下次到期 [s]
// [OUT ] bLinkLost   : BOOL                  ｜ TRUE = 超过允许丢失
// 计算口径 / formula:
//   到期：rElapsed ≥ rPeriod ；超时：rElapsed ≥ rPeriod × nMissAllow
//   剩余 = max(周期 − 已过, 0)
// 调用示例 / usage:
//   bD := FC_DL_HartBurstFrameCycle(rPeriodSec := 1.0, rElapsedSec := 1.2, nMissAllow := 3,
//           bFrameDue => bD, rUntilDueSec => rU, bLinkLost => bL);
//     // 已过 1.2 s > 1.0 s 到期，未超 3 周期 → bLinkLost=FALSE
// 扫描周期 / scan: 每 100 ms 或每收到一帧后复位计时
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址；CODESYS/TwinCAT/汇川/S7-1500 均可编译
// 测试状态 / test: 待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HartBurstFrameCycle : INT
VAR_INPUT
    rPeriodSec : REAL;   // 突发周期 [s]
    rElapsedSec: REAL;   // 已过时间 [s]
    nMissAllow : INT;    // 允许丢失周期数
END_VAR
VAR_OUTPUT
    bFrameDue   : BOOL;  // 到期
    rUntilDueSec: REAL;  // 距到期 [s]
    bLinkLost   : BOOL;  // 链路断
END_VAR
VAR CONSTANT
    DL_EPS : REAL := 0.0001;
END_VAR
VAR
    rLimit : REAL;
END_VAR

bFrameDue := FALSE;
rUntilDueSec := 0.0;
bLinkLost := FALSE;

IF rPeriodSec > DL_EPS THEN
    // 段 1｜到期判定
    IF rElapsedSec >= rPeriodSec THEN
        bFrameDue := TRUE;
        rUntilDueSec := 0.0;
    ELSE
        rUntilDueSec := rPeriodSec - rElapsedSec;
    END_IF;
    // 段 2｜丢帧超时
    rLimit := rPeriodSec * INT_TO_REAL(nMissAllow);
    IF rElapsedSec >= rLimit THEN
        bLinkLost := TRUE;
    END_IF;
END_IF;
FC_DL_HartBurstFrameCycle := REAL_TO_INT(rElapsedSec * 1000.0);

END_FUNCTION
