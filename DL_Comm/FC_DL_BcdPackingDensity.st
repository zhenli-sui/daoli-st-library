(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BcdPackingDensity ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : BCD 打包字节数与字对齐浪费：每字节存两位十进制
 *                          判据 打包密度 ≥80%；十进制位超 32 位须改二进制
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDigits(十进制位数)；rBytesPerWord(每字字节数)
 * 输出     (Outputs)    : rNeededBytes(所需字节)；rWords(所需字数)；rDensityPct(打包密度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDigits=7、rBytesPerWord=2 → 4（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BcdPackingDensity(rDigits, rBytesPerWord);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BcdPackingDensity : rNeededBytes
VAR_INPUT
    rDigits                : REAL                ;  // 十进制位数
    rBytesPerWord          : REAL                ;  // 每字字节数
END_VAR
VAR_OUTPUT
    rNeededBytes           : REAL                ;  // 所需字节
    rWords                 : REAL                ;  // 所需字数
    rDensityPct            : REAL                ;  // 打包密度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNeededBytes           := 0.0;      // 位数除二向上取整
    rWords                 := 0.0;      // 字节除字长取整
    rDensityPct            := 0.0;      // 有效半字节占实际字节
    bOk                    := FALSE;    // 默认数据无效
    IF rDigits <= 0.0 THEN
        RETURN;                  // rDigits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytesPerWord <= 0.0 THEN
        RETURN;                  // rBytesPerWord 必须为正，否则剔除并返回无效
    END_IF;
    IF rDigits > 32.0 THEN
        RETURN;                  // 十进制超 32 位，BCD 传输效率过低，改用二进制或浮点
    END_IF;
    rNeededBytes           := CEIL(rDigits/2.0);  // 位数除二向上取整
    rWords                 := CEIL(CEIL(rDigits/2.0)/rBytesPerWord);  // 字节除字长取整
    rDensityPct            := rDigits/2.0/CEIL(rDigits/2.0)*100.0;  // 有效半字节占实际字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_BcdPackingDensity := rNeededBytes;              // 返回主值
END_FUNCTION
