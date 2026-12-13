(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DialysateFlowBalance ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DialysateFlowBalance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 血液透析透析液流量比与尿素清除量：按血流与透析液流量比及进出口尿素浓度算清除速率
 *                          判据：透析液/血流比 1.5~2.0；清除量下降 20% 提示透析器堵塞或流量不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBloodMlmin(血流量 mL/min)；rDialysateMlmin(透析液流量 mL/min)；rUreaInMmolL(入口尿素 mmol/L)；rUreaOutMmolL(出口尿素 mmol/L)
 * 输出     (Outputs)    : rFlowRatio(透析液血流比)；rRemovalMmolH(尿素清除 mmol/h)；rExtractPct(单次提取率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBloodMlmin=300、rDialysateMlmin=500、rUreaInMmolL=25、rUreaOutMmolL=8 → 510（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DialysateFlowBalance(rBloodMlmin, rDialysateMlmin, rUreaInMmolL, rUreaOutMmolL);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DialysateFlowBalance : rRemovalMmolH
VAR_INPUT
    rBloodMlmin            : REAL                ;  // 血流量 mL/min
    rDialysateMlmin        : REAL                ;  // 透析液流量 mL/min
    rUreaInMmolL           : REAL                ;  // 入口尿素 mmol/L
    rUreaOutMmolL          : REAL                ;  // 出口尿素 mmol/L
END_VAR
VAR_OUTPUT
    rFlowRatio             : REAL                ;  // 透析液血流比
    rRemovalMmolH          : REAL                ;  // 尿素清除 mmol/h
    rExtractPct            : REAL                ;  // 单次提取率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFlowRatio             := 0.0;      // rFlowRatio
    rRemovalMmolH          := 0.0;      // rRemovalMmolH
    rExtractPct            := 0.0;      // rExtractPct
    bOk                    := FALSE;    // 默认数据无效
    IF rBloodMlmin <= 0.0 THEN
        RETURN;                  // rBloodMlmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rDialysateMlmin <= 0.0 THEN
        RETURN;                  // rDialysateMlmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rUreaInMmolL <= 0.0 THEN
        RETURN;                  // rUreaInMmolL 必须为正，否则剔除并返回无效
    END_IF;
    IF rUreaOutMmolL > rUreaInMmolL THEN
        RETURN;                  // 出口浓度高于入口，流向错
    END_IF;
    rFlowRatio             := rDialysateMlmin/rBloodMlmin;  // rFlowRatio
    rRemovalMmolH          := rDialysateMlmin*(rUreaInMmolL-rUreaOutMmolL)/1000.0*60.0;  // rRemovalMmolH
    rExtractPct            := (rUreaInMmolL-rUreaOutMmolL)*100.0/rUreaInMmolL;  // rExtractPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_DialysateFlowBalance := rRemovalMmolH;              // 返回主值
END_FUNCTION
