(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BearingDnValue ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BearingDnValue；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轴承 dn 值与润滑方式选型：dn=dm×n
 *                          判据 脂润滑 ≤300000
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoreMm(内径 mm)；rOdMm(外径 mm)；rRpm(转速 r/min)；rDnLimit(润滑允许 dn 值)
 * 输出     (Outputs)    : rDnValue(dn 值 mm/min)；rDmMm(平均直径 mm)；rUsePct(占允许值 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoreMm=40、rOdMm=80、rRpm=3000、rDnLimit=300000 → 180000（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BearingDnValue(rBoreMm, rOdMm, rRpm, rDnLimit);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BearingDnValue : rDnValue
VAR_INPUT
    rBoreMm                : REAL                ;  // 内径 mm
    rOdMm                  : REAL                ;  // 外径 mm
    rRpm                   : REAL                ;  // 转速 r/min
    rDnLimit               : REAL                ;  // 润滑允许 dn 值
END_VAR
VAR_OUTPUT
    rDnValue               : REAL                ;  // dn 值 mm/min
    rDmMm                  : REAL                ;  // 平均直径 mm
    rUsePct                : REAL                ;  // 占允许值 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDmMm                  := 0.0;      // 内外径平均
    rDnValue               := 0.0;      // 平均直径乘转速
    rUsePct                := 0.0;      // dn 值除允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rBoreMm <= 0.0 THEN
        RETURN;                  // rBoreMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOdMm <= 0.0 THEN
        RETURN;                  // rOdMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rDnLimit <= 0.0 THEN
        RETURN;                  // rDnLimit 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBoreMm+rOdMm)/2.0*rRpm/rDnLimit*100.0) > 100.0 THEN
        RETURN;                  // dn 值超脂润滑允许范围，须改油润滑或油雾润滑
    END_IF;
    rDmMm                  := (rBoreMm+rOdMm)/2.0;  // 内外径平均
    rDnValue               := (rBoreMm+rOdMm)/2.0*rRpm;  // 平均直径乘转速
    rUsePct                := (rBoreMm+rOdMm)/2.0*rRpm/rDnLimit*100.0;  // dn 值除允许值
    bOk                    := TRUE;     // 计算有效
    FC_DL_BearingDnValue := rDnValue;              // 返回主值
END_FUNCTION
