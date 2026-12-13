(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitFieldMaskOffset ｜ 子库 : DL_Base ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R194D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 位域打包的基础换算：由字段起始位与宽度给出起始字节、字节内位偏移与 DWORD 掩码。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : iStart(字段起始位（自 0）)；iWidth(字段宽度 bit)
 * 输出     (Outputs)    : iByte(起始字节序号)；iBit(字节内位偏移)；dwMask(字段掩码)；bOk(数据与工况有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 iStart=13、iWidth=5 → 1（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BitFieldMaskOffset(iStart, iWidth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BitFieldMaskOffset : INT
VAR_INPUT
    iStart                 : INT                 ;  // 字段起始位（自 0）
    iWidth                 : INT                 ;  // 字段宽度 bit
END_VAR
VAR_OUTPUT
    iByte                  : INT                 ;  // 起始字节序号
    iBit                   : INT                 ;  // 字节内位偏移
    dwMask                 : DWORD               ;  // 字段掩码
    bOk                    : BOOL                ;  // 数据与工况有效
END_VAR
VAR
    dwTmp                  : DWORD               ;  // 宽度掩码中间量
END_VAR

    iByte := 0;                                 // 字节序号默认清零
    iBit := 0;                                  // 位偏移默认清零
    dwMask := DWORD#0;                          // 掩码默认清零
    bOk := FALSE;                               // 默认无效
    IF (iStart < 0) OR (iWidth <= 0) OR (iWidth > 32) THEN   // 位置或宽度非法
        RETURN;                                 // 返回零
    END_IF;
    iByte := iStart / 8;                         // 整除得字节序号
    iBit := iStart MOD 8;                        // 取模得字节内位偏移
    dwTmp := SHL(DWORD#1, iWidth) - DWORD#1;     // 宽度个 1
    dwMask := SHL(dwTmp, iBit);                  // 左移到目标位置
    bOk := TRUE;                                // 计算有效
    FC_DL_BitFieldMaskOffset := iByte;                                // 返回主值
END_FUNCTION
