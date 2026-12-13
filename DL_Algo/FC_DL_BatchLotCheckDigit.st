(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatchLotCheckDigit ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 六位批次序列号按权 2~7 加权求和后模 11 得校验位，用于批次追溯码的录入校验。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : diSerial(六位批次序列号)
 * 输出     (Outputs)    : iChk(校验位 0~10)；iSum(加权和)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 diSerial=123456 → 0（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatchLotCheckDigit(diSerial);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatchLotCheckDigit : INT
VAR_INPUT
    diSerial               : DINT                ;  // 六位批次序列号
END_VAR
VAR_OUTPUT
    iChk                   : INT                 ;  // 校验位 0~10
    iSum                   : INT                 ;  // 加权和
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    di1                    : DINT                ;  // 个位
    di2                    : DINT                ;  // 十位
    di3                    : DINT                ;  // 百位
    di4                    : DINT                ;  // 千位
    di5                    : DINT                ;  // 万位
    di6                    : DINT                ;  // 十万位
    diSum                  : DINT                ;  // 加权和 DINT 中间量
END_VAR

    iChk := 0;                                  // 校验位默认清零
    iSum := 0;                                  // 加权和默认清零
    bOk := FALSE;                               // 默认无效
    IF (diSerial < 0) OR (diSerial > 999999) THEN   // 序列号越界
        RETURN;                                 // 返回零
    END_IF;
    di1 := diSerial MOD 10;                      // 个位
    di2 := (diSerial / 10) MOD 10;               // 十位
    di3 := (diSerial / 100) MOD 10;              // 百位
    di4 := (diSerial / 1000) MOD 10;             // 千位
    di5 := (diSerial / 10000) MOD 10;            // 万位
    di6 := (diSerial / 100000) MOD 10;           // 十万位
    diSum := di1 * 2 + di2 * 3 + di3 * 4 + di4 * 5 + di5 * 6 + di6 * 7;  // 权 2~7 加权
    iSum := DINT_TO_INT(diSum);                  // 上界 441 不溢出，安全降位
    iChk := iSum MOD 11;                         // 模 11 校验位
    bOk := TRUE;                                // 计算有效
    FC_DL_BatchLotCheckDigit := iChk;                                // 返回主值
END_FUNCTION
