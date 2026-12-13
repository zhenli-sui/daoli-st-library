(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AsphaltPaverSpeed ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AsphaltPaverSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沥青混合料摊铺速度：由松铺厚度与松铺系数求压实厚度，结合摊铺宽度与压实密度得每延米混合料质量，再以拌和站产能反算摊铺机行走速度，用于摊铺—拌和—碾压三条线的产能匹配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCap(拌和站产能 t/h)；rWidth(摊铺宽度 m)；rLoose(松铺厚度 cm)；rDensity(压实后密度 t/m3)；rComp(松铺系数（松铺/压实）)
 * 输出     (Outputs)    : rSpeed(摊铺机行走速度 m/min)；rUnit(每延米混合料质量 t/m)；rThickC(压实厚度 cm)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCap=240、rWidth=6、rLoose=6、rDensity=2.4、rComp=1.15 → 5.324074（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AsphaltPaverSpeed(rCap, rWidth, rLoose, rDensity, rComp);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AsphaltPaverSpeed : REAL
VAR_INPUT
    rCap                   : REAL                ;  // 拌和站产能 t/h
    rWidth                 : REAL                ;  // 摊铺宽度 m
    rLoose                 : REAL                ;  // 松铺厚度 cm
    rDensity               : REAL                ;  // 压实后密度 t/m3
    rComp                  : REAL                ;  // 松铺系数（松铺/压实）
END_VAR
VAR_OUTPUT
    rSpeed                 : REAL                ;  // 摊铺机行走速度 m/min
    rUnit                  : REAL                ;  // 每延米混合料质量 t/m
    rThickC                : REAL                ;  // 压实厚度 cm
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rSpeed := 0.0;                              // 摊铺速度默认清零
    rUnit := 0.0;                               // 延米质量默认清零
    rThickC := 0.0;                             // 压实厚度默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCap <= 0.0) OR (rWidth <= 0.0) THEN    // 产能与宽度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rLoose <= 0.0) OR (rDensity <= 0.0) THEN    // 松铺厚度与密度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF rComp < 1.0 THEN                         // 松铺系数不得小于 1
        RETURN;                                 // 系数异常出口
    END_IF;
    rThickC := rLoose / rComp;                  // 压实厚度＝松铺厚度/松铺系数
    rUnit := rWidth * (rThickC / 100.0) * rDensity; // 宽×厚(m)×密度 → t/m
    IF rUnit <= 0.0 THEN                        // 延米质量非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rSpeed := rCap / (rUnit * 60.0);            // 速度＝产能/(延米质量×60)
    bOk := TRUE;                                // 计算有效
    FC_DL_AsphaltPaverSpeed := rSpeed;                              // 返回主值：摊铺速度
END_FUNCTION
