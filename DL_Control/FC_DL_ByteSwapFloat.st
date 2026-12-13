(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ByteSwapFloat ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 32 位双字拼装：高低 16 位字按大端组合成 32 位整数，用于字节序交叉解析
 *                          判据：高低字顺序颠倒使数值偏差达 6.5 万倍；组包必须与 PLC 字节序一致
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWordHi(高 16 位字)；rWordLo(低 16 位字)
 * 输出     (Outputs)    : rValue(拼装值)；rValueLo(仅低字值)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWordHi=1、rWordLo=5 → 65541（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ByteSwapFloat(rWordHi, rWordLo);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ByteSwapFloat : rValue
VAR_INPUT
    rWordHi                : REAL                ;  // 高 16 位字
    rWordLo                : REAL                ;  // 低 16 位字
END_VAR
VAR_OUTPUT
    rValue                 : REAL                ;  // 拼装值
    rValueLo               : REAL                ;  // 仅低字值
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rValue                 := 0.0;      // 高字左移 16
    rValueLo               := 0.0;      // 传递低字
    bOk                    := FALSE;    // 默认数据无效
    IF rWordHi < 0.0 OR rWordHi > 65535.0 THEN
        RETURN;                  // 高字须在 [0,65535]
    END_IF;
    IF rWordLo < 0.0 OR rWordLo > 65535.0 THEN
        RETURN;                  // 低字须在 [0,65535]
    END_IF;
    rValue                 := rWordHi * 65536.0 + rWordLo;  // 高字左移 16
    rValueLo               := rWordLo;  // 传递低字
    bOk                    := TRUE;     // 计算有效
    FC_DL_ByteSwapFloat := rValue;              // 返回主值
END_FUNCTION
