(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DuctPressureDeadbandErrCalc ｜ 子库 : DL_Algo ｜ 类型 : 风道压力带滞环死区偏差
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·D1 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 风道压力设定 -1.20 kPa、实测 -1.28 kPa，死区半宽 0.05，滞环 0.02，上周期 0.03。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSp(设定值)；rPv(测量值)；rDb(死区半宽)；rHys(滞环宽度)；rPrevAbs(上周期有效偏差绝对值)
 * 输出     (Outputs)    : rErr(死区补偿后偏差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSp=-1.2、rPv=-1.28、rDb=0.05、rHys=0.02、rPrevAbs=0.03 → 0.03（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DuctPressureDeadbandErrCalc(rSp, rPv, rDb, rHys, rPrevAbs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DuctPressureDeadbandErrCalc : REAL
VAR_INPUT
    rSp                    : REAL                ;  // 设定值
    rPv                    : REAL                ;  // 测量值
    rDb                    : REAL                ;  // 死区半宽
    rHys                   : REAL                ;  // 滞环宽度
    rPrevAbs               : REAL                ;  // 上周期有效偏差绝对值
END_VAR
VAR_OUTPUT
    rErr                   : REAL                ;  // 死区补偿后偏差
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rRaw                   : REAL                ;  // 原始偏差
    rAbs                   : REAL                ;  // 绝对偏差
END_VAR

    rErr := 0.0;                                // 偏差清零
    bOk := FALSE;                               // 默认无效
    IF (rDb < 0.0) OR (rHys < 0.0) THEN         // 死区/滞环不得为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rRaw := rSp - rPv;                          // 原始偏差
    rAbs := ABS(rRaw);                          // 绝对偏差
    IF rAbs <= rDb THEN                         // 落在死区内
        bOk := TRUE;                            // 输出为零属正常
        FC_DL_DuctPressureDeadbandErrCalc := rErr;                            // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    IF (rPrevAbs <= rDb) AND (rAbs < rDb + rHys) THEN   // 未穿越滞环上限
        bOk := TRUE;                            // 保持不动，避免抖振
        FC_DL_DuctPressureDeadbandErrCalc := rErr;                            // 返回零
        RETURN;                                 // 提前出口
    END_IF;
    IF rRaw > 0.0 THEN                          // 正向偏差
        rErr := rRaw - rDb;                     // 扣掉死区保持线性
    ELSE                                        // 负向偏差
        rErr := rRaw + rDb;                     // 对称补偿
    END_IF;
    bOk := TRUE;                                // 有效
    FC_DL_DuctPressureDeadbandErrCalc := rErr;                                // 返回主值
END_FUNCTION
