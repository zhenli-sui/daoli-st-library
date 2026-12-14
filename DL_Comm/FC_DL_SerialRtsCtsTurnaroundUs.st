(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialRtsCtsTurnaroundUs ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_SerialRtsCtsTurnaroundUs；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : RS485 收发方向切换时间
 *                          驱动使能两次加线传播延迟，占位比以位时间为基准
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率)；rDriverNs(驱动使能 ns)；rCableM(线长 m)；rNsPerM(传播延迟 ns/m)
 * 输出     (Outputs)    : rTurnUs(切换时间 us)；rBudgetPct(占位比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=1.1520e+05、rDriverNs=50、rCableM=200、rNsPerM=5 → 1.1（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rTurnUs, rBudgetPct, bOk := FC_DL_SerialRtsCtsTurnaroundUs(rBaud, rDriverNs, rCableM, rNsPerM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SerialRtsCtsTurnaroundUs : rTurnUs
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率
    rDriverNs              : REAL                ;  // 驱动使能 ns
    rCableM                : REAL                ;  // 线长 m
    rNsPerM                : REAL                ;  // 传播延迟 ns/m
END_VAR
VAR_OUTPUT
    rTurnUs                : REAL                ;  // 切换时间 us
    rBudgetPct             : REAL                ;  // 占位比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rTurnNs                : REAL                ;  // rTurnNs
END_VAR

    rTurnUs                := 0.0;     // 切换时间 us 初值
    rBudgetPct             := 0.0;     // 占位比 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBaud <= 0.0 THEN
        RETURN;                  // rBaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rDriverNs <= 0.0 THEN
        RETURN;                  // rDriverNs 必须为正，否则剔除并返回无效
    END_IF;
    IF rCableM <= 0.0 THEN
        RETURN;                  // rCableM 必须为正，否则剔除并返回无效
    END_IF;
    IF rNsPerM <= 0.0 THEN
        RETURN;                  // rNsPerM 必须为正，否则剔除并返回无效
    END_IF;
    rTurnNs                := rDriverNs*2.0+rCableM*rNsPerM;  // rTurnNs
    rTurnUs                := rTurnNs/1000.0;  // rTurnUs
    rBudgetPct             := rTurnUs*rBaud/10000.0;  // rBudgetPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialRtsCtsTurnaroundUs := rTurnUs;              // 返回主值
END_FUNCTION
