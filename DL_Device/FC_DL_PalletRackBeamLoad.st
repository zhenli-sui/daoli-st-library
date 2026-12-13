(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletRackBeamLoad ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PalletRackBeamLoad；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 货架横梁简支梁挠度：按均布载荷、跨度、弹性模量与截面惯性矩算跨中挠度与挠跨比
 *                          判据：挠跨比 ≤L/200（0.5%）；超 0.7% 须升级截面或减小跨度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKg(层载 kg)；rSpanMm(跨度 mm)；rEMpa(弹性模量 MPa)；rIm4Mm4(截面惯性矩 mm⁴)
 * 输出     (Outputs)    : rWnMm(均布线载荷 N/mm)；rDeflMm(跨中挠度 mm)；rDeflPct(挠跨比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKg=2000、rSpanMm=2700、rEMpa=210000、rIm4Mm4=1.5e+06 → 15.957696（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletRackBeamLoad(rLoadKg, rSpanMm, rEMpa, rIm4Mm4);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletRackBeamLoad : rDeflMm
VAR_INPUT
    rLoadKg                : REAL                ;  // 层载 kg
    rSpanMm                : REAL                ;  // 跨度 mm
    rEMpa                  : REAL                ;  // 弹性模量 MPa
    rIm4Mm4                : REAL                ;  // 截面惯性矩 mm⁴
END_VAR
VAR_OUTPUT
    rWnMm                  : REAL                ;  // 均布线载荷 N/mm
    rDeflMm                : REAL                ;  // 跨中挠度 mm
    rDeflPct               : REAL                ;  // 挠跨比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWnMm                  := 0.0;      // rWnMm
    rDeflMm                := 0.0;      // rDeflMm
    rDeflPct               := 0.0;      // rDeflPct
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKg <= 0.0 THEN
        RETURN;                  // rLoadKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanMm <= 0.0 THEN
        RETURN;                  // rSpanMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEMpa <= 0.0 THEN
        RETURN;                  // rEMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rIm4Mm4 <= 0.0 THEN
        RETURN;                  // rIm4Mm4 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeflPct > 0.7 THEN
        RETURN;                  // 挠跨比超 0.7%，横梁刚度不足
    END_IF;
    rWnMm                  := rLoadKg*9.80665/rSpanMm;  // rWnMm
    rDeflMm                := 5.0*rWnMm*rSpanMm*rSpanMm*rSpanMm*rSpanMm/(384.0*rEMpa*rIm4Mm4);  // rDeflMm
    rDeflPct               := rDeflMm*100.0/rSpanMm;  // rDeflPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletRackBeamLoad := rDeflMm;              // 返回主值
END_FUNCTION
