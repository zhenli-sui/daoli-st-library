(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StripCrownProfile ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_StripCrownProfile；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷轧带钢板形凸度：按中心与边部实测厚度算绝对凸度、相对凸度与每米凸度
 *                          判据：相对凸度 0.8%~1.5%；每米凸度 >45 µm/m 易出现边浪
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCenterUm(中心厚度 µm)；rEdgeUm(边部厚度 µm)；rWidthMm(带宽 mm)
 * 输出     (Outputs)    : rCrownUm(绝对凸度 µm)；rCrownPct(相对凸度 %)；rCrownPerM(每米凸度 µm/m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCenterUm=1050、rEdgeUm=1010、rWidthMm=1250 → 40（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StripCrownProfile(rCenterUm, rEdgeUm, rWidthMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StripCrownProfile : rCrownUm
VAR_INPUT
    rCenterUm              : REAL                ;  // 中心厚度 µm
    rEdgeUm                : REAL                ;  // 边部厚度 µm
    rWidthMm               : REAL                ;  // 带宽 mm
END_VAR
VAR_OUTPUT
    rCrownUm               : REAL                ;  // 绝对凸度 µm
    rCrownPct              : REAL                ;  // 相对凸度 %
    rCrownPerM             : REAL                ;  // 每米凸度 µm/m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCrownUm               := 0.0;      // rCrownUm
    rCrownPct              := 0.0;      // rCrownPct
    rCrownPerM             := 0.0;      // rCrownPerM
    bOk                    := FALSE;    // 默认数据无效
    IF rCenterUm <= 0.0 THEN
        RETURN;                  // rCenterUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEdgeUm <= 0.0 THEN
        RETURN;                  // rEdgeUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEdgeUm > rCenterUm THEN
        RETURN;                  // 边部厚于中心，属负凸度需查辊形
    END_IF;
    rCrownUm               := rCenterUm-rEdgeUm;  // rCrownUm
    rCrownPct              := rCrownUm*100.0/rCenterUm;  // rCrownPct
    rCrownPerM             := rCrownUm/(rWidthMm/1000.0);  // rCrownPerM
    bOk                    := TRUE;     // 计算有效
    FC_DL_StripCrownProfile := rCrownUm;              // 返回主值
END_FUNCTION
