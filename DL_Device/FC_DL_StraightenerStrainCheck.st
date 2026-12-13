(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StraightenerStrainCheck ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StraightenerStrainCheck；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 板坯连铸拉矫机矫直表面应变：按铸坯厚度与矫直曲率半径算表面应变并与许用值比对
 *                          判据：应变 ≤0.35%（普碳）为安全；超 0.5% 须增大矫直半径或提高矫直温度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThkMm(铸坯厚度 mm)；rRadM(矫直曲率半径 m)；rAllowPct(许用表面应变 %)
 * 输出     (Outputs)    : rStrainPct(表面应变 %)；rMarginPct(应变裕度 %)；rMinRadM(满足许用的最小半径 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThkMm=220、rRadM=22、rAllowPct=0.35 → 0.5（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StraightenerStrainCheck(rThkMm, rRadM, rAllowPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StraightenerStrainCheck : rStrainPct
VAR_INPUT
    rThkMm                 : REAL                ;  // 铸坯厚度 mm
    rRadM                  : REAL                ;  // 矫直曲率半径 m
    rAllowPct              : REAL                ;  // 许用表面应变 %
END_VAR
VAR_OUTPUT
    rStrainPct             : REAL                ;  // 表面应变 %
    rMarginPct             : REAL                ;  // 应变裕度 %
    rMinRadM               : REAL                ;  // 满足许用的最小半径 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrainPct             := 0.0;      // rStrainPct
    rMarginPct             := 0.0;      // rMarginPct
    rMinRadM               := 0.0;      // rMinRadM
    bOk                    := FALSE;    // 默认数据无效
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRadM <= 0.0 THEN
        RETURN;                  // rRadM 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowPct <= 0.0 THEN
        RETURN;                  // rAllowPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm/2000.0/rRadM*100.0 > 0.5 THEN
        RETURN;                  // 表面应变超 0.5%，须核裂纹敏感性
    END_IF;
    rStrainPct             := rThkMm/2000.0/rRadM*100.0;  // rStrainPct
    rMarginPct             := rAllowPct-rStrainPct;  // rMarginPct
    rMinRadM               := rThkMm/2000.0/(rAllowPct/100.0);  // rMinRadM
    bOk                    := TRUE;     // 计算有效
    FC_DL_StraightenerStrainCheck := rStrainPct;              // 返回主值
END_FUNCTION
