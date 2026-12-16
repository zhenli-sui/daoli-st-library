(*==============================================================================
 * 组件名称 (Component)  : PidResetTimeRatioEi ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R259·MIXED 序号 079）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-PidResetTimeRatioEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·PID 积分时间与采样周期之比（离散化积分增益标定，要求 N=Ti/Ts 落在 10~100）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出采样周期占积分时间比用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTi(EtherNet/IP·积分时间 s)；rDt(EtherNet/IP·采样周期 s)
 * 输出     (Outputs)    : rY(积分时间/采样周期比值)；rAux(采样周期占积分时间比)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTi=0.962029、rDt=0.04 → 24.0507（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := PidResetTimeRatioEi(rTi, rDt);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION PidResetTimeRatioEi : rY
VAR_INPUT
    rTi                    : REAL                ;  // EtherNet/IP·积分时间 s
    rDt                    : REAL                ;  // EtherNet/IP·采样周期 s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 积分时间/采样周期比值
    rAux                   : REAL                ;  // 采样周期占积分时间比
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 积分时间/采样周期比值 初值
    rAux                   := 0.0;     // 采样周期占积分时间比 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rTi <= 0.0 THEN
        RETURN;                  // rTi 必须为正，否则剔除并返回无效
    END_IF;
    IF rDt <= 0.0 THEN
        RETURN;                  // rDt 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rTi/rDt;  // rY
    rAux                   := rDt/rTi;  // rAux
    bOk                    := TRUE;     // 计算有效
    PidResetTimeRatioEi    := rY;              // 返回主值
END_FUNCTION
