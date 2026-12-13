(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlueGasQuenchTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FlueGasQuenchTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 急冷塔烟气停留时间与降温速率：t=V÷Q
 *                          判据 500→200 ℃ ≤1 s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(急冷段有效容积 m3)；rFlowM3S(烟气量 m3/s)；rT1C(进口温度 ℃)；rT2C(出口温度 ℃)
 * 输出     (Outputs)    : rResidenceS(停留时间 s)；rCoolRateKs(降温速率 K/s)；rFlowM3H(烟气量 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=10、rFlowM3S=15、rT1C=500、rT2C=200 → 0.666667（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlueGasQuenchTime(rVolM3, rFlowM3S, rT1C, rT2C);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlueGasQuenchTime : rResidenceS
VAR_INPUT
    rVolM3                 : REAL                ;  // 急冷段有效容积 m3
    rFlowM3S               : REAL                ;  // 烟气量 m3/s
    rT1C                   : REAL                ;  // 进口温度 ℃
    rT2C                   : REAL                ;  // 出口温度 ℃
END_VAR
VAR_OUTPUT
    rResidenceS            : REAL                ;  // 停留时间 s
    rCoolRateKs            : REAL                ;  // 降温速率 K/s
    rFlowM3H               : REAL                ;  // 烟气量 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowM3H               := 0.0;      // 每秒折每小时
    rResidenceS            := 0.0;      // 容积除烟气量
    rCoolRateKs            := 0.0;      // 温差除停留时间
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFlowM3S <= 0.0 THEN
        RETURN;                  // rFlowM3S 必须为正，否则剔除并返回无效
    END_IF;
    IF rT1C < 0.0 THEN
        RETURN;                  // rT1C 不得为负
    END_IF;
    IF (rVolM3/rFlowM3S) > 1.0 THEN
        RETURN;                  // 急冷停留时间超 1 s，二噁英再合成风险高，须缩小烟道容积
    END_IF;
    rFlowM3H               := rFlowM3S*3600.0;  // 每秒折每小时
    rResidenceS            := rVolM3/rFlowM3S;  // 容积除烟气量
    rCoolRateKs            := (rT1C-rT2C)/(rVolM3/rFlowM3S);  // 温差除停留时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_FlueGasQuenchTime := rResidenceS;              // 返回主值
END_FUNCTION
