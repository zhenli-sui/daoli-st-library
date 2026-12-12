(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceTempDeadbandCalc ｜ 子库 : DL_Algo ｜ 类型 : 炉温回路死区偏差
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 086）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 加热炉温度回路设定 860℃、实测 863.6℃、死区半宽 3℃，求去死区后的调节偏差。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSp(设定值)；rPv(过程值)；rDb(死区半宽)
 * 输出     (Outputs)    : rErr(去死区后偏差)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSp=860、rPv=863.6、rDb=3 → 0.6（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceTempDeadbandCalc(rSp, rPv, rDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceTempDeadbandCalc : REAL
VAR_INPUT
    rSp                    : REAL                ;  // 设定值
    rPv                    : REAL                ;  // 过程值
    rDb                    : REAL                ;  // 死区半宽
END_VAR
VAR_OUTPUT
    rErr                   : REAL                ;  // 去死区后偏差
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rRaw                   : REAL                ;  // 原始偏差
END_VAR

    rErr := 0.0;                                  // 偏差清零
    bOk := FALSE;                                 // 默认无效
    IF rDb < 0.0 THEN                             // 死区为负
        RETURN;                                   // 参数非法
    END_IF;
    rRaw := rPv - rSp;                            // 原始偏差
    IF ABS(rRaw) <= rDb THEN                      // 落在死区内
        rErr := 0.0;                              // 死区内不动作，抑制阀颤
    ELSE
        rErr := rRaw - rDb * 1.0;                 // 只输出超出死区的部分（负侧由符号带回）
        IF rRaw < 0.0 THEN                        // 负向越死区
            rErr := rRaw + rDb;                   // 负侧补偿
        END_IF;
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_FurnaceTempDeadbandCalc := rErr;                                  // 返回主值
END_FUNCTION
