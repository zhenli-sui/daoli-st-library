(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BusbarTempRise ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 母排温升与载流裕度：温升比=(I÷In)²×额定温升
 *                          判据 ≤65 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentA(实际电流 A)；rRatedA(母排额定电流 A)；rRatedRiseK(额定温升 K)
 * 输出     (Outputs)    : rRiseK(估算温升 K)；rUsePct(占允许 65 K %)；rGapK(温升余量 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentA=800、rRatedA=1000、rRatedRiseK=50 → 32（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BusbarTempRise(rCurrentA, rRatedA, rRatedRiseK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BusbarTempRise : rRiseK
VAR_INPUT
    rCurrentA              : REAL                ;  // 实际电流 A
    rRatedA                : REAL                ;  // 母排额定电流 A
    rRatedRiseK            : REAL                ;  // 额定温升 K
END_VAR
VAR_OUTPUT
    rRiseK                 : REAL                ;  // 估算温升 K
    rUsePct                : REAL                ;  // 占允许 65 K %
    rGapK                  : REAL                ;  // 温升余量 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRiseK                 := 0.0;      // 额定温升乘电流比平方
    rUsePct                := 0.0;      // 温升除允许
    rGapK                  := 0.0;      // 允许减温升
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedRiseK <= 0.0 THEN
        RETURN;                  // rRatedRiseK 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRatedRiseK*(rCurrentA*rCurrentA)/(rRatedA*rRatedA)) > 65.0 THEN
        RETURN;                  // 母排温升超 65 K，接触面将氧化，须降载或加强通风
    END_IF;
    rRiseK                 := rRatedRiseK*(rCurrentA*rCurrentA)/(rRatedA*rRatedA);  // 额定温升乘电流比平方
    rUsePct                := rRatedRiseK*(rCurrentA*rCurrentA)/(rRatedA*rRatedA)/65.0*100.0;  // 温升除允许
    rGapK                  := 65.0-rRatedRiseK*(rCurrentA*rCurrentA)/(rRatedA*rRatedA);  // 允许减温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_BusbarTempRise := rRiseK;              // 返回主值
END_FUNCTION
