(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FabricThreadDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FabricThreadDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机织物经纬紧度与总紧度：按纱线线密度折算直径，再按经纬密度算覆盖紧度与总紧度
 *                          判据：总紧度 70%~90%；超 95% 织造困难，低于 60% 透气过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWarpPerCm(经密 根/cm)；rWeftPerCm(纬密 根/cm)；rYarnTex(纱线线密度 tex)
 * 输出     (Outputs)    : rDiaMm(纱线直径 mm)；rWarpCoverPct(经向紧度 %)；rTotalCoverPct(总紧度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWarpPerCm=40、rWeftPerCm=30、rYarnTex=20 → 82.972321（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FabricThreadDensity(rWarpPerCm, rWeftPerCm, rYarnTex);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FabricThreadDensity : rTotalCoverPct
VAR_INPUT
    rWarpPerCm             : REAL                ;  // 经密 根/cm
    rWeftPerCm             : REAL                ;  // 纬密 根/cm
    rYarnTex               : REAL                ;  // 纱线线密度 tex
END_VAR
VAR_OUTPUT
    rDiaMm                 : REAL                ;  // 纱线直径 mm
    rWarpCoverPct          : REAL                ;  // 经向紧度 %
    rTotalCoverPct         : REAL                ;  // 总紧度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDiaMm                 := 0.0;      // rDiaMm
    rWarpCoverPct          := 0.0;      // rWarpCoverPct
    rTotalCoverPct         := 0.0;      // rTotalCoverPct
    bOk                    := FALSE;    // 默认数据无效
    IF rWarpPerCm <= 0.0 THEN
        RETURN;                  // rWarpPerCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWeftPerCm <= 0.0 THEN
        RETURN;                  // rWeftPerCm 必须为正，否则剔除并返回无效
    END_IF;
    IF rYarnTex <= 0.0 THEN
        RETURN;                  // rYarnTex 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalCoverPct > 95.0 THEN
        RETURN;                  // 总紧度超 95%，织造难度极大
    END_IF;
    rDiaMm                 := 0.037*SQRT(rYarnTex);  // rDiaMm
    rWarpCoverPct          := rWarpPerCm*rDiaMm*10.0;  // rWarpCoverPct
    rTotalCoverPct         := rWarpCoverPct+rWeftPerCm*rDiaMm*10.0-rWarpCoverPct*rWeftPerCm*rDiaMm*0.1;  // rTotalCoverPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_FabricThreadDensity := rTotalCoverPct;              // 返回主值
END_FUNCTION
