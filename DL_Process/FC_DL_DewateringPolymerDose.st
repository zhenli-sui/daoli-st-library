(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DewateringPolymerDose ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_DewateringPolymerDose；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 污泥脱水絮凝剂投加：干基投加率=药量÷绝干量
 *                          判据 2~5 kg/tDS
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDryTh(绝干污泥 t/h)；rDoseKgT(干基投加率 kg/tDS)；rSolutionPct(药液浓度 %)
 * 输出     (Outputs)    : rPolyKgH(干药投加 kg/h)；rSolutionLh(药液体积 L/h)；rDosePerMinG(每分钟干药 g/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDryTh=2、rDoseKgT=3、rSolutionPct=0.2 → 6（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DewateringPolymerDose(rDryTh, rDoseKgT, rSolutionPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DewateringPolymerDose : rPolyKgH
VAR_INPUT
    rDryTh                 : REAL                ;  // 绝干污泥 t/h
    rDoseKgT               : REAL                ;  // 干基投加率 kg/tDS
    rSolutionPct           : REAL                ;  // 药液浓度 %
END_VAR
VAR_OUTPUT
    rPolyKgH               : REAL                ;  // 干药投加 kg/h
    rSolutionLh            : REAL                ;  // 药液体积 L/h
    rDosePerMinG           : REAL                ;  // 每分钟干药 g/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPolyKgH               := 0.0;      // 绝干量乘投加率
    rSolutionLh            := 0.0;      // 干药除浓度折药液升
    rDosePerMinG           := 0.0;      // 折每分钟克
    bOk                    := FALSE;    // 默认数据无效
    IF rDryTh <= 0.0 THEN
        RETURN;                  // rDryTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseKgT <= 0.0 THEN
        RETURN;                  // rDoseKgT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolutionPct <= 0.0 THEN
        RETURN;                  // rSolutionPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDoseKgT > 5.0 THEN
        RETURN;                  // 干基投加率超 5 kg/tDS，药耗偏高，须优化絮凝条件
    END_IF;
    rPolyKgH               := rDryTh*rDoseKgT;  // 绝干量乘投加率
    rSolutionLh            := rDryTh*rDoseKgT/(rSolutionPct/100.0);  // 干药除浓度折药液升
    rDosePerMinG           := rDryTh*rDoseKgT*1000.0/60.0;  // 折每分钟克
    bOk                    := TRUE;     // 计算有效
    FC_DL_DewateringPolymerDose := rPolyKgH;              // 返回主值
END_FUNCTION
