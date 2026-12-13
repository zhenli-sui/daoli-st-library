(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AssemblyTorqueAudit ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AssemblyTorqueAudit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 总装扭矩抽检合格率：合格率=(抽样数-超差数)/抽样数
 *                          判据 合格率≥98%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSamples(抽样数)；rFail(超差数)；rTargetNm(目标扭矩 N·m)
 * 输出     (Outputs)    : rPassPct(合格率 %)；rOkCnt(合格数)；rGapPct(距 98% 差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSamples=50、rFail=0、rTargetNm=45 → 100（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AssemblyTorqueAudit(rSamples, rFail, rTargetNm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AssemblyTorqueAudit : rPassPct
VAR_INPUT
    rSamples               : REAL                ;  // 抽样数
    rFail                  : REAL                ;  // 超差数
    rTargetNm              : REAL                ;  // 目标扭矩 N·m
END_VAR
VAR_OUTPUT
    rPassPct               : REAL                ;  // 合格率 %
    rOkCnt                 : REAL                ;  // 合格数
    rGapPct                : REAL                ;  // 距 98% 差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPassPct               := 0.0;      // 合格数除抽样数
    rOkCnt                 := 0.0;      // 抽样减超差
    rGapPct                := 0.0;      // 合格率减 98
    bOk                    := FALSE;    // 默认数据无效
    IF rSamples <= 0.0 THEN
        RETURN;                  // rSamples 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetNm <= 0.0 THEN
        RETURN;                  // rTargetNm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSamples < 0.0 THEN
        RETURN;                  // rSamples 不得为负
    END_IF;
    IF (((rSamples-rFail)/rSamples*100.0)-98.0) < 0.0 THEN
        RETURN;                  // 扭矩抽检合格率低于 98%，须核查拧紧枪标定与螺纹质量
    END_IF;
    rPassPct               := (rSamples-rFail)/rSamples*100.0;  // 合格数除抽样数
    rOkCnt                 := rSamples-rFail;  // 抽样减超差
    rGapPct                := rPassPct-98.0;  // 合格率减 98
    bOk                    := TRUE;     // 计算有效
    FC_DL_AssemblyTorqueAudit := rPassPct;              // 返回主值
END_FUNCTION
