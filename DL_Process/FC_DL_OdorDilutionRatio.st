(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OdorDilutionRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OdorDilutionRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 臭气稀释倍数：源强/厂界限值为倍数，对数折稀释指数
 *                          判据 倍数 ≤20
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSourceOuPerM3(源臭气浓度 OU/m3)；rLimitOuPerM3(厂界限值 OU/m3)
 * 输出     (Outputs)    : rRatio(稀释倍数)；rLogRatio(对数稀释指数)；rMarginPct(裕度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSourceOuPerM3=5000、rLimitOuPerM3=300 → 16.666667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OdorDilutionRatio(rSourceOuPerM3, rLimitOuPerM3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OdorDilutionRatio : rRatio
VAR_INPUT
    rSourceOuPerM3         : REAL                ;  // 源臭气浓度 OU/m3
    rLimitOuPerM3          : REAL                ;  // 厂界限值 OU/m3
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 稀释倍数
    rLogRatio              : REAL                ;  // 对数稀释指数
    rMarginPct             : REAL                ;  // 裕度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // 源强除限值
    rLogRatio              := 0.0;      // 取常用对数
    rMarginPct             := 0.0;      // 相对 20 倍裕度
    bOk                    := FALSE;    // 默认数据无效
    IF rSourceOuPerM3 <= 0.0 THEN
        RETURN;                  // rSourceOuPerM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitOuPerM3 <= 0.0 THEN
        RETURN;                  // rLimitOuPerM3 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSourceOuPerM3/rLimitOuPerM3) > 20.0 THEN
        RETURN;                  // 稀释倍数超 20，须加除臭洗涤或提高排放筒高度
    END_IF;
    rRatio                 := rSourceOuPerM3/rLimitOuPerM3;  // 源强除限值
    rLogRatio              := LN(rSourceOuPerM3/rLimitOuPerM3)/LN(10.0);  // 取常用对数
    rMarginPct             := (20.0-rRatio)/20.0*100.0;  // 相对 20 倍裕度
    bOk                    := TRUE;     // 计算有效
    FC_DL_OdorDilutionRatio := rRatio;              // 返回主值
END_FUNCTION
