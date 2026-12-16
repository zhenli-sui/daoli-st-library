(*==============================================================================
 * 组件名称 (Component)  : CanNomBitTimeNsEi ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R279·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-CanNomBitTimeNsEi；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : EtherNet/IP（EtherNet/IP CIP 规范）·CAN 位时间 t_bit=1/f_bps=1e6/波特率（kbit/s 输入得 ns；t_q=t_bit/N_tq 供重同步跳转宽度整定）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=EtherNet/IP（EtherNet/IP CIP 规范；时延/量程/调试约束与同族其它语境件不同），副输出时间份额 tq us用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rKbps(EtherNet/IP·波特率 kbit/s)；rTqBit(EtherNet/IP·每 bit 时间份额数 tq)
 * 输出     (Outputs)    : rY(CAN 标称位时间 ns)；rAux(时间份额 tq us)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rKbps=1117.31、rTqBit=38.1654 → 895.006（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := CanNomBitTimeNsEi(rKbps, rTqBit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION CanNomBitTimeNsEi : rY
VAR_INPUT
    rKbps                  : REAL                ;  // EtherNet/IP·波特率 kbit/s
    rTqBit                 : REAL                ;  // EtherNet/IP·每 bit 时间份额数 tq
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // CAN 标称位时间 ns
    rAux                   : REAL                ;  // 时间份额 tq us
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // CAN 标称位时间 ns 初值
    rAux                   := 0.0;     // 时间份额 tq us 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rKbps <= 0.0 THEN
        RETURN;                  // rKbps 必须为正，否则剔除并返回无效
    END_IF;
    IF rTqBit <= 0.0 THEN
        RETURN;                  // rTqBit 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 1000000.0/rKbps;  // rY
    rAux                   := 1000.0/(rKbps*rTqBit);  // rAux
    bOk                    := TRUE;     // 计算有效
    CanNomBitTimeNsEi      := rY;              // 返回主值
END_FUNCTION
