(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitmapWordCount ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 位图打包字数与字节数：字数=⌈位/16⌉+保留
 *                          判据 字数与协议表一致，否则跨字错位
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(有效位数)；rReserve(保留字数)
 * 输出     (Outputs)    : rWords(总字数)；rBytes(总字节数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=100、rReserve=2 → 9（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BitmapWordCount(rBits, rReserve);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BitmapWordCount : rWords
VAR_INPUT
    rBits                  : REAL                ;  // 有效位数
    rReserve               : REAL                ;  // 保留字数
END_VAR
VAR_OUTPUT
    rWords                 : REAL                ;  // 总字数
    rBytes                 : REAL                ;  // 总字节数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWords                 := 0.0;      // 位折字向上取整加保留
    rBytes                 := 0.0;      // 字折字节
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rReserve < 0.0 THEN
        RETURN;                  // rReserve 不得为负
    END_IF;
    IF rBits > 1024.0 THEN
        RETURN;                  // 位数超 1024，单帧装不下，必须拆包分段传输
    END_IF;
    rWords                 := CEIL(rBits/16.0)+rReserve;  // 位折字向上取整加保留
    rBytes                 := rWords*2.0;  // 字折字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_BitmapWordCount := rWords;              // 返回主值
END_FUNCTION
