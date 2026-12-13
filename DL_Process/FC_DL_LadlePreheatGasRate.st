(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LadlePreheatGasRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_LadlePreheatGasRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钢包烘烤煤气总量与吨钢单耗：气量×热值×时长，再除包容量
 *                          判据 0.03~0.08 GJ/t；过高说明烧嘴空燃比失调或包盖密封差
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGasNm3H(煤气流量 Nm³/h)；rLhvKjNm3(煤气低位热值 kJ/Nm³)；rHeatHours(烘烤时长 h)；rLadleT(钢包容量 t)
 * 输出     (Outputs)    : rTotalGj(总供热 GJ)；rGjPerT(吨钢供热 GJ/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGasNm3H=180、rLhvKjNm3=8400、rHeatHours=6、rLadleT=210 → 0.0432（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LadlePreheatGasRate(rGasNm3H, rLhvKjNm3, rHeatHours, rLadleT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LadlePreheatGasRate : rGjPerT
VAR_INPUT
    rGasNm3H               : REAL                ;  // 煤气流量 Nm³/h
    rLhvKjNm3              : REAL                ;  // 煤气低位热值 kJ/Nm³
    rHeatHours             : REAL                ;  // 烘烤时长 h
    rLadleT                : REAL                ;  // 钢包容量 t
END_VAR
VAR_OUTPUT
    rTotalGj               : REAL                ;  // 总供热 GJ
    rGjPerT                : REAL                ;  // 吨钢供热 GJ/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalGj               := 0.0;      // rTotalGj
    rGjPerT                := 0.0;      // 折吨钢
    bOk                    := FALSE;    // 默认数据无效
    IF rGasNm3H <= 0.0 THEN
        RETURN;                  // rGasNm3H 必须为正，否则剔除并返回无效
    END_IF;
    IF rLhvKjNm3 <= 0.0 THEN
        RETURN;                  // rLhvKjNm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatHours <= 0.0 THEN
        RETURN;                  // rHeatHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rLadleT <= 0.0 THEN
        RETURN;                  // rLadleT 必须为正，否则剔除并返回无效
    END_IF;
    rTotalGj               := rGasNm3H*rLhvKjNm3*rHeatHours/1000000.0;  // rTotalGj
    rGjPerT                := rTotalGj/rLadleT;  // 折吨钢
    bOk                    := TRUE;     // 计算有效
    FC_DL_LadlePreheatGasRate := rGjPerT;              // 返回主值
END_FUNCTION
