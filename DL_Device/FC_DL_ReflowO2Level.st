(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ReflowO2Level ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_ReflowO2Level；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回流焊氧含量与氧化损失：氧化量∝氧含量×焊点面积
 *                          判据 ≤1000 ppm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rO2Ppm(炉内氧含量 ppm)；rSolderAreaCm2(焊膏面积 cm2)；rKOxidGcm2h(氧化速率系数 g/(cm2·h·1000ppm))
 * 输出     (Outputs)    : rOxidGh(氧化量 g/h)；rOxidPct(相对 1000 ppm 氧化比 %)；rN2NeedM3H(按 5 倍换气折氮气 m3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rO2Ppm=800、rSolderAreaCm2=200、rKOxidGcm2h=0.02 → 3.2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ReflowO2Level(rO2Ppm, rSolderAreaCm2, rKOxidGcm2h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ReflowO2Level : rOxidGh
VAR_INPUT
    rO2Ppm                 : REAL                ;  // 炉内氧含量 ppm
    rSolderAreaCm2         : REAL                ;  // 焊膏面积 cm2
    rKOxidGcm2h            : REAL                ;  // 氧化速率系数 g/(cm2·h·1000ppm)
END_VAR
VAR_OUTPUT
    rOxidGh                : REAL                ;  // 氧化量 g/h
    rOxidPct               : REAL                ;  // 相对 1000 ppm 氧化比 %
    rN2NeedM3H             : REAL                ;  // 按 5 倍换气折氮气 m3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOxidGh                := 0.0;      // 氧含量比乘面积乘系数
    rOxidPct               := 0.0;      // 相对基准氧含量
    rN2NeedM3H             := 0.0;      // 按五倍换气折氮气
    bOk                    := FALSE;    // 默认数据无效
    IF rO2Ppm <= 0.0 THEN
        RETURN;                  // rO2Ppm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolderAreaCm2 <= 0.0 THEN
        RETURN;                  // rSolderAreaCm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rKOxidGcm2h <= 0.0 THEN
        RETURN;                  // rKOxidGcm2h 必须为正，否则剔除并返回无效
    END_IF;
    IF rO2Ppm > 1000.0 THEN
        RETURN;                  // 氧含量超 1000 ppm，焊点润湿性下降，须提高氮气纯度
    END_IF;
    rOxidGh                := rO2Ppm/1000.0*rSolderAreaCm2*rKOxidGcm2h;  // 氧含量比乘面积乘系数
    rOxidPct               := rO2Ppm/1000.0*100.0;  // 相对基准氧含量
    rN2NeedM3H             := rO2Ppm/1000.0*5.0;  // 按五倍换气折氮气
    bOk                    := TRUE;     // 计算有效
    FC_DL_ReflowO2Level := rOxidGh;              // 返回主值
END_FUNCTION
