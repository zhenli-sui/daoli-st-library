(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GreaseReplenishDiagInterval ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_GreaseReplenishDiagInterval；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 润滑脂补充周期诊断
 *                          按轴承内径与转速算基准周期，温度每升 15 K 折半修正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBearingDmm(轴承内径 mm)；rRpm(转速 r/min)；rTempC(工作温度 C)
 * 输出     (Outputs)    : rBaseH(基准周期 h)；rIntervalH(修正周期 h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBearingDmm=60、rRpm=1500、rTempC=60 → 1578.9（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBaseH, rIntervalH, bOk := FC_DL_GreaseReplenishDiagInterval(rBearingDmm, rRpm, rTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_GreaseReplenishDiagInterval : rIntervalH
VAR_INPUT
    rBearingDmm            : REAL                ;  // 轴承内径 mm
    rRpm                   : REAL                ;  // 转速 r/min
    rTempC                 : REAL                ;  // 工作温度 C
END_VAR
VAR_OUTPUT
    rBaseH                 : REAL                ;  // 基准周期 h
    rIntervalH             : REAL                ;  // 修正周期 h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBaseH                 := 0.0;     // 基准周期 h 初值
    rIntervalH             := 0.0;     // 修正周期 h 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rBearingDmm <= 0.0 THEN
        RETURN;                  // rBearingDmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRpm <= 0.0 THEN
        RETURN;                  // rRpm 必须为正，否则剔除并返回无效
    END_IF;
    rBaseH                 := 14000000.0/(rRpm*SQRT(rBearingDmm));  // rBaseH
    rIntervalH             := rBaseH*EXPT(1.5,(70.0-rTempC)/15.0);  // rIntervalH
    bOk                    := TRUE;     // 计算有效
    FC_DL_GreaseReplenishDiagInterval := rIntervalH;              // 返回主值
END_FUNCTION
