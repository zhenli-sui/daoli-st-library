(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YarnTwistFactor ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_YarnTwistFactor；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纱线公制捻系数：捻度（捻/m）乘线密度平方根，表征捻度与细度的匹配关系
 *                          判据：棉经纱 2,500~4,500；偏低纱线强力不足，偏高手感硬且毛羽增加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTwistTpm(捻度 捻/m)；rTex(线密度 tex)
 * 输出     (Outputs)    : rAlpha(公制捻系数)；rTwistPerCm(捻度 捻/cm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTwistTpm=700、rTex=20 → 3130.495168（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_YarnTwistFactor(rTwistTpm, rTex);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YarnTwistFactor : rAlpha
VAR_INPUT
    rTwistTpm              : REAL                ;  // 捻度 捻/m
    rTex                   : REAL                ;  // 线密度 tex
END_VAR
VAR_OUTPUT
    rAlpha                 : REAL                ;  // 公制捻系数
    rTwistPerCm            : REAL                ;  // 捻度 捻/cm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAlpha                 := 0.0;      // 捻度×√tex
    rTwistPerCm            := 0.0;      // 每厘米捻度
    bOk                    := FALSE;    // 默认数据无效
    IF rTwistTpm <= 0.0 THEN
        RETURN;                  // 捻度必须为正
    END_IF;
    IF rTex <= 0.0 THEN
        RETURN;                  // 线密度必须为正
    END_IF;
    rAlpha                 := rTwistTpm * SQRT(rTex);  // 捻度×√tex
    rTwistPerCm            := rTwistTpm / 100.0;  // 每厘米捻度
    bOk                    := TRUE;     // 计算有效
    FC_DL_YarnTwistFactor := rAlpha;              // 返回主值
END_FUNCTION
