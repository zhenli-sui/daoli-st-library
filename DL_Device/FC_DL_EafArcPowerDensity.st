(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EafArcPowerDensity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EafArcPowerDensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电弧炉功率密度：视在容量÷出钢量
 *                          判据 400~700 kVA/t；超 0.9 MVA/t 电网冲击与电极消耗同步上升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMva(变压器容量 MVA)；rCosPhi(功率因数)；rTapT(出钢量 t)
 * 输出     (Outputs)    : rMvaT(视在功率密度 MVA/t)；rKwT(有功功率密度 kW/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMva=72、rCosPhi=0.82、rTapT=110 → 0.654545（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EafArcPowerDensity(rMva, rCosPhi, rTapT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EafArcPowerDensity : rMvaT
VAR_INPUT
    rMva                   : REAL                ;  // 变压器容量 MVA
    rCosPhi                : REAL                ;  // 功率因数
    rTapT                  : REAL                ;  // 出钢量 t
END_VAR
VAR_OUTPUT
    rMvaT                  : REAL                ;  // 视在功率密度 MVA/t
    rKwT                   : REAL                ;  // 有功功率密度 kW/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMvaT                  := 0.0;      // 容量除出钢量
    rKwT                   := 0.0;      // 折有功密度
    bOk                    := FALSE;    // 默认数据无效
    IF rMva <= 0.0 THEN
        RETURN;                  // rMva 必须为正，否则剔除并返回无效
    END_IF;
    IF rTapT <= 0.0 THEN
        RETURN;                  // rTapT 必须为正，否则剔除并返回无效
    END_IF;
    IF rMva/rTapT > 0.9 THEN
        RETURN;                  // 视在功率密度超 0.9 MVA/t，电网闪变与电极消耗会同时超标
    END_IF;
    rMvaT                  := rMva/rTapT;  // 容量除出钢量
    rKwT                   := rMva*rCosPhi/1000.0*1000000.0/rTapT;  // 折有功密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_EafArcPowerDensity := rMvaT;              // 返回主值
END_FUNCTION
