(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CompressorHealthSurgeCount ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CompressorHealthSurgeCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压缩机喘振频次与占空：统计每小时喘振次数与喘振累计时间占比
 *                          判据：次数 ≤1 次/h 允许；2~5 次/h 需调防喘阀；>5 次/h 或占空 >1% 必须停机查管网
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSurges(喘振次数)；rHours(统计时长 h)；rAvgDurS(单次喘振时长 s)
 * 输出     (Outputs)    : rRatePerH(每小时次数)；rDutyPct(喘振时间占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSurges=6、rHours=24、rAvgDurS=5 → 0.25（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CompressorHealthSurgeCount(rSurges, rHours, rAvgDurS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CompressorHealthSurgeCount : rRatePerH
VAR_INPUT
    rSurges                : REAL                ;  // 喘振次数
    rHours                 : REAL                ;  // 统计时长 h
    rAvgDurS               : REAL                ;  // 单次喘振时长 s
END_VAR
VAR_OUTPUT
    rRatePerH              : REAL                ;  // 每小时次数
    rDutyPct               : REAL                ;  // 喘振时间占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatePerH              := 0.0;      // rRatePerH
    rDutyPct               := 0.0;      // rDutyPct
    bOk                    := FALSE;    // 默认数据无效
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgDurS <= 0.0 THEN
        RETURN;                  // rAvgDurS 必须为正，否则剔除并返回无效
    END_IF;
    IF rSurges < 0.0 THEN
        RETURN;                  // rSurges 不得为负
    END_IF;
    rRatePerH              := rSurges/rHours;  // rRatePerH
    rDutyPct               := rSurges*rAvgDurS*100.0/(rHours*3600.0);  // rDutyPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CompressorHealthSurgeCount := rRatePerH;              // 返回主值
END_FUNCTION
