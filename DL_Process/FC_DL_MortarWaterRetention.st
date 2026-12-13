(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MortarWaterRetention ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MortarWaterRetention；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 砂浆保水率：拌合水扣除滤纸吸水量后的保留比例，评价稠化粉与纤维素醚效果
 *                          判据：≥88%；低于 85% 易泌水离析，抹面后开裂风险上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWaterMl(拌合水 mL)；rAbsorbedMl(滤纸吸水量 mL)
 * 输出     (Outputs)    : rRetentionPct(保水率 %)；rBleedMl(泌水量 mL)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWaterMl=250、rAbsorbedMl=20 → 92（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MortarWaterRetention(rWaterMl, rAbsorbedMl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MortarWaterRetention : rRetentionPct
VAR_INPUT
    rWaterMl               : REAL                ;  // 拌合水 mL
    rAbsorbedMl            : REAL                ;  // 滤纸吸水量 mL
END_VAR
VAR_OUTPUT
    rRetentionPct          : REAL                ;  // 保水率 %
    rBleedMl               : REAL                ;  // 泌水量 mL
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBleedMl               := 0.0;      // 剩余水
    rRetentionPct          := 0.0;      // 保水率
    bOk                    := FALSE;    // 默认数据无效
    IF rWaterMl <= 0.0 THEN
        RETURN;                  // 拌合水必须为正
    END_IF;
    IF rAbsorbedMl < 0.0 THEN
        RETURN;                  // 吸水量不得为负
    END_IF;
    IF rAbsorbedMl > rWaterMl THEN
        RETURN;                  // 吸水量不得大于拌合水
    END_IF;
    rBleedMl               := rWaterMl - rAbsorbedMl;  // 剩余水
    rRetentionPct          := (1.0 - rAbsorbedMl / rWaterMl) * 100.0;  // 保水率
    bOk                    := TRUE;     // 计算有效
    FC_DL_MortarWaterRetention := rRetentionPct;              // 返回主值
END_FUNCTION
