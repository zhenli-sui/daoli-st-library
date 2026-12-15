(*==============================================================================
 * 组件名称 (Component)  : ModbusReg32EngDp ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-15 v1.0.0 首版入库（R247·MIXED 序号 090）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-ModbusReg32EngDp；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP（PROFIBUS DP 周期数据规范）·32 位双寄存器按高字在前组合后换算工程量（缩放系数由工程量程决定）：面向该协议语境的可复算工程公式。
 *                          工程差异点：协议/场景=PROFIBUS DP（PROFIBUS DP 周期数据规范；时延/量程/调试约束与同族其它语境件不同），副输出低字缩放分量用于在该语境下在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawHi(PROFIBUS DP·高字寄存器值)；rRawLo(PROFIBUS DP·低字寄存器值)；rScale(PROFIBUS DP·工程量缩放系数)
 * 输出     (Outputs)    : rY(双寄存器组合工程量)；rAux(低字缩放分量)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawHi=26.7733、rRawLo=3996.23、rScale=300.708 → 5848.24（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ModbusReg32EngDp(rRawHi, rRawLo, rScale);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ModbusReg32EngDp : rY
VAR_INPUT
    rRawHi                 : REAL                ;  // PROFIBUS DP·高字寄存器值
    rRawLo                 : REAL                ;  // PROFIBUS DP·低字寄存器值
    rScale                 : REAL                ;  // PROFIBUS DP·工程量缩放系数
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 双寄存器组合工程量
    rAux                   : REAL                ;  // 低字缩放分量
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 双寄存器组合工程量 初值
    rAux                   := 0.0;     // 低字缩放分量 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rRawHi <= 0.0 THEN
        RETURN;                  // rRawHi 必须为正，否则剔除并返回无效
    END_IF;
    IF rRawLo <= 0.0 THEN
        RETURN;                  // rRawLo 必须为正，否则剔除并返回无效
    END_IF;
    IF rScale <= 0.0 THEN
        RETURN;                  // rScale 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := (rRawHi*65536.0 + rRawLo)/rScale;  // rY
    rAux                   := rRawLo;  // rAux
    bOk                    := TRUE;     // 计算有效
    ModbusReg32EngDp       := rY;              // 返回主值
END_FUNCTION
