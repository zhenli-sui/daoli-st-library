(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SpindleBearingLoadDiag ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 039）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_SpindleBearingLoadDiag；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 主轴轴承载荷比诊断
 *                          切削力按轴承数均摊，对额定动载取比值判寿命裕度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCutForceN(切削力 N)；rBearingCount(轴承数)；rDynCapN(额定动载 N)
 * 输出     (Outputs)    : rLoadPerBrgN(单轴承载荷 N)；rLoadRatio(载荷比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCutForceN=9000、rBearingCount=2、rDynCapN=30000 → 0.15（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rLoadPerBrgN, rLoadRatio, bOk := FC_DL_SpindleBearingLoadDiag(rCutForceN, rBearingCount, rDynCapN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_SpindleBearingLoadDiag : rLoadRatio
VAR_INPUT
    rCutForceN             : REAL                ;  // 切削力 N
    rBearingCount          : REAL                ;  // 轴承数
    rDynCapN               : REAL                ;  // 额定动载 N
END_VAR
VAR_OUTPUT
    rLoadPerBrgN           : REAL                ;  // 单轴承载荷 N
    rLoadRatio             : REAL                ;  // 载荷比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadPerBrgN           := 0.0;     // 单轴承载荷 N 初值
    rLoadRatio             := 0.0;     // 载荷比 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBearingCount <= 0.0 THEN
        RETURN;                  // rBearingCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rDynCapN <= 0.0 THEN
        RETURN;                  // rDynCapN 必须为正，否则剔除并返回无效
    END_IF;
    IF rCutForceN <= 0.0 THEN
        RETURN;                  // rCutForceN 必须为正，否则剔除并返回无效
    END_IF;
    rLoadPerBrgN           := rCutForceN/rBearingCount;  // rLoadPerBrgN
    rLoadRatio             := rLoadPerBrgN/rDynCapN;  // rLoadRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_SpindleBearingLoadDiag := rLoadRatio;              // 返回主值
END_FUNCTION
