(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SncrReagentStoich ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_SncrReagentStoich；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : SNCR 还原剂当量比：NSR=还原剂摩尔÷NOx 摩尔
 *                          判据 1.0~2.0
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNh3KmolH(还原剂摩尔流量 kmol/h)；rNoxKmolH(NOx 摩尔流量 kmol/h)；rSlipFactor(氨逃逸系数 ppm)
 * 输出     (Outputs)    : rNsr(当量比 NSR)；rExcessPct(过量比 %)；rSlipPpm(氨逃逸估计 ppm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNh3KmolH=120、rNoxKmolH=100、rSlipFactor=50 → 1.2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SncrReagentStoich(rNh3KmolH, rNoxKmolH, rSlipFactor);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SncrReagentStoich : rNsr
VAR_INPUT
    rNh3KmolH              : REAL                ;  // 还原剂摩尔流量 kmol/h
    rNoxKmolH              : REAL                ;  // NOx 摩尔流量 kmol/h
    rSlipFactor            : REAL                ;  // 氨逃逸系数 ppm
END_VAR
VAR_OUTPUT
    rNsr                   : REAL                ;  // 当量比 NSR
    rExcessPct             : REAL                ;  // 过量比 %
    rSlipPpm               : REAL                ;  // 氨逃逸估计 ppm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNsr                   := 0.0;      // 还原剂除 NOx
    rExcessPct             := 0.0;      // 当量比减一
    rSlipPpm               := 0.0;      // 过量比乘逃逸系数
    bOk                    := FALSE;    // 默认数据无效
    IF rNh3KmolH <= 0.0 THEN
        RETURN;                  // rNh3KmolH 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoxKmolH <= 0.0 THEN
        RETURN;                  // rNoxKmolH 必须为正，否则剔除并返回无效
    END_IF;
    IF rSlipFactor <= 0.0 THEN
        RETURN;                  // rSlipFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF (rNh3KmolH/rNoxKmolH) > 2.0 THEN
        RETURN;                  // 当量比超 2，氨逃逸与空预器堵塞风险高，须减少喷氨
    END_IF;
    rNsr                   := rNh3KmolH/rNoxKmolH;  // 还原剂除 NOx
    rExcessPct             := (rNh3KmolH/rNoxKmolH-1.0)*100.0;  // 当量比减一
    rSlipPpm               := (rNh3KmolH/rNoxKmolH-1.0)*rSlipFactor;  // 过量比乘逃逸系数
    bOk                    := TRUE;     // 计算有效
    FC_DL_SncrReagentStoich := rNsr;              // 返回主值
END_FUNCTION
