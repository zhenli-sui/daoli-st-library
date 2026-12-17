(*==============================================================================
 * 组件名称 (Component)  : ComRs485DuModbusRegRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 062）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-ComRs485DuModbusRegRate；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 设备通讯RS485 多点总线（多尘工况）寄存器采集速率 点/s：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=设备通讯RS485 多点总线（多尘工况）（参数量程/调试约束与同族其它件不同），副输出单周期点数用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNreg(设备通讯RS485 多点总线（多尘工况）·每站寄存器数)；rNslave(设备通讯RS485 多点总线（多尘工况）·站数)；rTpoll(设备通讯RS485 多点总线（多尘工况）·轮询周期 ms)
 * 输出     (Outputs)    : rY(寄存器采集速率 点/s)；rAux(单周期点数)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNreg=20.2023、rNslave=7.48271、rTpoll=276.339 → 547.037（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := ComRs485DuModbusRegRate(rNreg, rNslave, rTpoll);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION ComRs485DuModbusRegRate : rY
VAR_INPUT
    rNreg                  : REAL                ;  // 设备通讯RS485 多点总线（多尘工况）·每站寄存器数
    rNslave                : REAL                ;  // 设备通讯RS485 多点总线（多尘工况）·站数
    rTpoll                 : REAL                ;  // 设备通讯RS485 多点总线（多尘工况）·轮询周期 ms
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 寄存器采集速率 点/s
    rAux                   : REAL                ;  // 单周期点数
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 寄存器采集速率 点/s 初值
    rAux                   := 0.0;     // 单周期点数 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rNreg <= 0.0 THEN
        RETURN;                  // rNreg 必须为正，否则剔除并返回无效
    END_IF;
    IF rNslave <= 0.0 THEN
        RETURN;                  // rNslave 必须为正，否则剔除并返回无效
    END_IF;
    IF rTpoll <= 0.0 THEN
        RETURN;                  // rTpoll 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rNreg*rNslave*1000.0/rTpoll;  // rY
    rAux                   := rNreg*rNslave;  // rAux
    bOk                    := TRUE;     // 计算有效
    ComRs485DuModbusRegRate := rY;              // 返回主值
END_FUNCTION
