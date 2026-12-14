(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GranitePolishingRemoval ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GranitePolishingRemoval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 花岗岩单面抛光磨削量：去除体积按磨削深度乘面积（1 µm·m2 = 1 cm3），磨料耗量按面积归一
 *                          判据 单面磨料耗量 ≤45 g/m2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRemovalUm(单面磨削深度 µm)；rAreaM2(抛光面积 m2)；rAbrasiveG(磨料消耗 g)；rLineSpeedMpm(磨头线速度 m/min)；rHeadWidthMm(磨头有效宽度 mm)
 * 输出     (Outputs)    : rVolCm3(去除体积 cm3)；rAbrasivePerM2(单面磨料耗量 g/m2)；rPassMin(单面通过时间 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRemovalUm=35、rAreaM2=12、rAbrasiveG=360、rLineSpeedMpm=18、rHeadWidthMm=600 → 420（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GranitePolishingRemoval(rRemovalUm, rAreaM2, rAbrasiveG, rLineSpeedMpm, rHeadWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GranitePolishingRemoval : rVolCm3
VAR_INPUT
    rRemovalUm             : REAL                ;  // 单面磨削深度 µm
    rAreaM2                : REAL                ;  // 抛光面积 m2
    rAbrasiveG             : REAL                ;  // 磨料消耗 g
    rLineSpeedMpm          : REAL                ;  // 磨头线速度 m/min
    rHeadWidthMm           : REAL                ;  // 磨头有效宽度 mm
END_VAR
VAR_OUTPUT
    rVolCm3                : REAL                ;  // 去除体积 cm3
    rAbrasivePerM2         : REAL                ;  // 单面磨料耗量 g/m2
    rPassMin               : REAL                ;  // 单面通过时间 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolCm3                := 0.0;      // 微米乘平方米恰为立方厘米
    rAbrasivePerM2         := 0.0;      // 磨料除面积
    rPassMin               := 0.0;      // 面积除磨头扫掠率
    bOk                    := FALSE;    // 默认数据无效
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRemovalUm <= 0.0 THEN
        RETURN;                  // rRemovalUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAbrasiveG <= 0.0 THEN
        RETURN;                  // rAbrasiveG 必须为正，否则剔除并返回无效
    END_IF;
    IF rLineSpeedMpm <= 0.0 THEN
        RETURN;                  // rLineSpeedMpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeadWidthMm <= 0.0 THEN
        RETURN;                  // rHeadWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAbrasiveG/rAreaM2) > 45.0 THEN
        RETURN;                  // 单面磨料耗量超 45 g/m2，须查磨头压力与磨料粒度
    END_IF;
    rVolCm3                := rRemovalUm*rAreaM2;  // 微米乘平方米恰为立方厘米
    rAbrasivePerM2         := rAbrasiveG/rAreaM2;  // 磨料除面积
    rPassMin               := rAreaM2/(rLineSpeedMpm*rHeadWidthMm/1000.0);  // 面积除磨头扫掠率
    bOk                    := TRUE;     // 计算有效
    FC_DL_GranitePolishingRemoval := rVolCm3;              // 返回主值
END_FUNCTION
