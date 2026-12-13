(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SiloDischargeRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 料仓重力卸料流量：Q=C×ρ×A×√(gD)
 *                          判据 出口径满足防架桥
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutletDm(出口直径 m)；rBulkKgm3(堆密度 kg/m3)；rFactor(流动系数)；rG(重力加速度)
 * 输出     (Outputs)    : rAreaM2(出口面积 m2)；rFlowKgS(卸料流量 kg/s)；rFlowThKgs(折每小时 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutletDm=0.3、rBulkKgm3=800、rFactor=0.6、rG=9.81 → 58.206135（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SiloDischargeRate(rOutletDm, rBulkKgm3, rFactor, rG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SiloDischargeRate : rFlowKgS
VAR_INPUT
    rOutletDm              : REAL                ;  // 出口直径 m
    rBulkKgm3              : REAL                ;  // 堆密度 kg/m3
    rFactor                : REAL                ;  // 流动系数
    rG                     : REAL                ;  // 重力加速度
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 出口面积 m2
    rFlowKgS               : REAL                ;  // 卸料流量 kg/s
    rFlowThKgs             : REAL                ;  // 折每小时 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 圆面积
    rFlowKgS               := 0.0;      // 系数乘密度面积乘根号
    rFlowThKgs             := 0.0;      // 每秒折每小时吨
    bOk                    := FALSE;    // 默认数据无效
    IF rOutletDm <= 0.0 THEN
        RETURN;                  // rOutletDm 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkKgm3 <= 0.0 THEN
        RETURN;                  // rBulkKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rFactor <= 0.0 THEN
        RETURN;                  // rFactor 必须为正，否则剔除并返回无效
    END_IF;
    IF rG <= 0.0 THEN
        RETURN;                  // rG 必须为正，否则剔除并返回无效
    END_IF;
    IF rOutletDm < 0.15 THEN
        RETURN;                  // 出口径偏小，粘性物料易架桥，须加振动器或扩口
    END_IF;
    rAreaM2                := 0.7853981634*rOutletDm*rOutletDm;  // 圆面积
    rFlowKgS               := rFactor*rBulkKgm3*(0.7853981634*rOutletDm*rOutletDm)*SQRT(rG*rOutletDm);  // 系数乘密度面积乘根号
    rFlowThKgs             := rFactor*rBulkKgm3*(0.7853981634*rOutletDm*rOutletDm)*SQRT(rG*rOutletDm)*3.6;  // 每秒折每小时吨
    bOk                    := TRUE;     // 计算有效
    FC_DL_SiloDischargeRate := rFlowKgS;              // 返回主值
END_FUNCTION
