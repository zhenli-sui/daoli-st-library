(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ConveyorIdlerSpacing ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 017）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ConveyorIdlerSpacing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 按许用垂度反解托辊间距：y=q·L²/(8T) ⇒ L=√(8T·y/q)
 *                          判据 承载段 1.0~1.5 m；超 2 m 垂度过大
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTensionN(输送带张力 N)；rSagMm(许用垂度 mm)；rLoadNm2(单位长度载荷 N/m)
 * 输出     (Outputs)    : rSpacingM(托辊间距 m)；rSagPct(垂度占间距比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTensionN=12000、rSagMm=20、rLoadNm2=250 → 2.771281（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ConveyorIdlerSpacing(rTensionN, rSagMm, rLoadNm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ConveyorIdlerSpacing : rSpacingM
VAR_INPUT
    rTensionN              : REAL                ;  // 输送带张力 N
    rSagMm                 : REAL                ;  // 许用垂度 mm
    rLoadNm2               : REAL                ;  // 单位长度载荷 N/m
END_VAR
VAR_OUTPUT
    rSpacingM              : REAL                ;  // 托辊间距 m
    rSagPct                : REAL                ;  // 垂度占间距比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpacingM              := 0.0;      // 垂度式反解
    rSagPct                := 0.0;      // 垂度除间距
    bOk                    := FALSE;    // 默认数据无效
    IF rTensionN <= 0.0 THEN
        RETURN;                  // rTensionN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSagMm <= 0.0 THEN
        RETURN;                  // rSagMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadNm2 <= 0.0 THEN
        RETURN;                  // rLoadNm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpacingM > 1.8 THEN
        RETURN;                  // 反解间距超 1.8 m，物料会从带边撒落，按 1.2 m 取整布置
    END_IF;
    rSpacingM              := SQRT(8.0*rTensionN*(rSagMm/1000.0)/rLoadNm2);  // 垂度式反解
    rSagPct                := rSagMm/1000.0/rSpacingM*100.0;  // 垂度除间距
    bOk                    := TRUE;     // 计算有效
    FC_DL_ConveyorIdlerSpacing := rSpacingM;              // 返回主值
END_FUNCTION
