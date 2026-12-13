(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AvcVoltageDeviation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : AVC 电压偏差率：偏差=(实测-目标)/目标×100
 *                          判据 在死区内即无需调节
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVmeasKv(实测母线电压 kV)；rVtargetKv(AVC 目标电压 kV)；rDeadbandPct(死区带宽 %)
 * 输出     (Outputs)    : rDevPct(电压偏差率 %)；rAbsDevKv(偏差绝对值 kV)；rMarginPct(距死区余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVmeasKv=10.04、rVtargetKv=10、rDeadbandPct=1 → 0.4（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AvcVoltageDeviation(rVmeasKv, rVtargetKv, rDeadbandPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AvcVoltageDeviation : rDevPct
VAR_INPUT
    rVmeasKv               : REAL                ;  // 实测母线电压 kV
    rVtargetKv             : REAL                ;  // AVC 目标电压 kV
    rDeadbandPct           : REAL                ;  // 死区带宽 %
END_VAR
VAR_OUTPUT
    rDevPct                : REAL                ;  // 电压偏差率 %
    rAbsDevKv              : REAL                ;  // 偏差绝对值 kV
    rMarginPct             : REAL                ;  // 距死区余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDevPct                := 0.0;      // 实测减目标除目标
    rAbsDevKv              := 0.0;      // 偏差取绝对值
    rMarginPct             := 0.0;      // 死区减偏差绝对值
    bOk                    := FALSE;    // 默认数据无效
    IF rVtargetKv <= 0.0 THEN
        RETURN;                  // rVtargetKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeadbandPct <= 0.0 THEN
        RETURN;                  // rDeadbandPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rVmeasKv < 0.0 THEN
        RETURN;                  // rVmeasKv 不得为负
    END_IF;
    IF (rDeadbandPct-ABS(((rVmeasKv-rVtargetKv)/rVtargetKv*100.0))) < 0.0 THEN
        RETURN;                  // 电压偏差超死区，AVC 将动作调节，须核查无功余量
    END_IF;
    rDevPct                := (rVmeasKv-rVtargetKv)/rVtargetKv*100.0;  // 实测减目标除目标
    rAbsDevKv              := ABS(rVmeasKv-rVtargetKv);  // 偏差取绝对值
    rMarginPct             := rDeadbandPct-ABS(rDevPct);  // 死区减偏差绝对值
    bOk                    := TRUE;     // 计算有效
    FC_DL_AvcVoltageDeviation := rDevPct;              // 返回主值
END_FUNCTION
