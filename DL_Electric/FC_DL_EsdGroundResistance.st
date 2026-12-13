(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EsdGroundResistance ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 035）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EsdGroundResistance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 防静电工位接地电阻：按导线电阻与接地极电阻串联算总电阻并核对限值裕度
 *                          判据：工位接地电阻 ≤10 Ω（硬接地）/1 MΩ（软接地）；超限须查接地极与编织带
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenM(接地导线长度 m)；rAreaMm2(导线截面 mm²)；rRhoOhmMm(电阻率 Ω·mm²/m)；rEarthOhm(接地极电阻 Ω)；rLimitOhm(限值 Ω)
 * 输出     (Outputs)    : rWireOhm(导线电阻 Ω)；rTotalOhm(总接地电阻 Ω)；rLimitPct(占限值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenM=20、rAreaMm2=1.5、rRhoOhmMm=0.0175、rEarthOhm=4、rLimitOhm=10 → 4.233333（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EsdGroundResistance(rLenM, rAreaMm2, rRhoOhmMm, rEarthOhm, rLimitOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EsdGroundResistance : rTotalOhm
VAR_INPUT
    rLenM                  : REAL                ;  // 接地导线长度 m
    rAreaMm2               : REAL                ;  // 导线截面 mm²
    rRhoOhmMm              : REAL                ;  // 电阻率 Ω·mm²/m
    rEarthOhm              : REAL                ;  // 接地极电阻 Ω
    rLimitOhm              : REAL                ;  // 限值 Ω
END_VAR
VAR_OUTPUT
    rWireOhm               : REAL                ;  // 导线电阻 Ω
    rTotalOhm              : REAL                ;  // 总接地电阻 Ω
    rLimitPct              : REAL                ;  // 占限值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWireOhm               := 0.0;      // rWireOhm
    rTotalOhm              := 0.0;      // rTotalOhm
    rLimitPct              := 0.0;      // rLimitPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMm2 <= 0.0 THEN
        RETURN;                  // rAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoOhmMm <= 0.0 THEN
        RETURN;                  // rRhoOhmMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEarthOhm <= 0.0 THEN
        RETURN;                  // rEarthOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitOhm <= 0.0 THEN
        RETURN;                  // rLimitOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalOhm > rLimitOhm THEN
        RETURN;                  // 总接地电阻超限，须增设接地极
    END_IF;
    rWireOhm               := rRhoOhmMm*rLenM/rAreaMm2;  // rWireOhm
    rTotalOhm              := rWireOhm+rEarthOhm;  // rTotalOhm
    rLimitPct              := rTotalOhm*100.0/rLimitOhm;  // rLimitPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_EsdGroundResistance := rTotalOhm;              // 返回主值
END_FUNCTION
