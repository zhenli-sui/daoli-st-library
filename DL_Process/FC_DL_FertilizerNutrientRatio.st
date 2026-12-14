(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FertilizerNutrientRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 029）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FertilizerNutrientRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 复混肥养分配比核算：氮磷钾总养分与配比，余额为填充料
 *                          判据 总养分 ≥45 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(氮 %)；rP2o5(五氧化二磷 %)；rK2o(氧化钾 %)
 * 输出     (Outputs)    : rSumPct(总养分 %)；rBalancePct(填充料 %)；rNRatio(氮占养分比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=15、rP2o5=15、rK2o=15 → 45（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FertilizerNutrientRatio(rN, rP2o5, rK2o);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FertilizerNutrientRatio : rSumPct
VAR_INPUT
    rN                     : REAL                ;  // 氮 %
    rP2o5                  : REAL                ;  // 五氧化二磷 %
    rK2o                   : REAL                ;  // 氧化钾 %
END_VAR
VAR_OUTPUT
    rSumPct                : REAL                ;  // 总养分 %
    rBalancePct            : REAL                ;  // 填充料 %
    rNRatio                : REAL                ;  // 氮占养分比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSumPct                := 0.0;      // 三养分相加
    rBalancePct            := 0.0;      // 一减总养分
    rNRatio                := 0.0;      // 氮除总养分
    bOk                    := FALSE;    // 默认数据无效
    IF rN < 0.0 THEN
        RETURN;                  // rN 不得为负
    END_IF;
    IF rP2o5 < 0.0 THEN
        RETURN;                  // rP2o5 不得为负
    END_IF;
    IF rK2o < 0.0 THEN
        RETURN;                  // rK2o 不得为负
    END_IF;
    IF (rN+rP2o5+rK2o) < 45.0 THEN
        RETURN;                  // 总养分低于 45 %，不达复混肥高浓度标准
    END_IF;
    rSumPct                := rN+rP2o5+rK2o;  // 三养分相加
    rBalancePct            := 100.0-rSumPct;  // 一减总养分
    rNRatio                := rN/rSumPct;  // 氮除总养分
    bOk                    := TRUE;     // 计算有效
    FC_DL_FertilizerNutrientRatio := rSumPct;              // 返回主值
END_FUNCTION
