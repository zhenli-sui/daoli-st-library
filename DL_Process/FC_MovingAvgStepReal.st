(*==============================================================================
 * 组件名称 (Component)  : FC_MovingAvgStepReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   滑动均值单步更新（定长环形窗口）；窗口大小越界返回 0，调用方须初始化 iWriteIdx 与 iCount。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rNewVal        : REAL                   新采样值
//   aWin           : ARRAY[0..31] OF REAL   定长窗口缓冲（会被更新）
//   iWinSize       : INT                    窗口大小 1..32
//   iWriteIdx      : INT                    写指针（会被更新）
//   iCount         : INT                    已填充个数（会被更新）
// 计算口径 / formula: MAVG = 环形缓冲写入后对已填充样本求均值
// 调用示例 / usage:
//   rRet := FC_MovingAvgStepReal(1.0, aWin, 1, iWriteIdx, iCount);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_MovingAvgStepReal : REAL
VAR_INPUT
    rNewVal : REAL;   // 新采样值
    iWinSize : INT;   // 窗口大小 1..32
END_VAR
VAR_IN_OUT
    aWin : ARRAY[0..31] OF REAL;   // 定长窗口缓冲（会被更新）
    iWriteIdx : INT;   // 写指针（会被更新）
    iCount : INT;   // 已填充个数（会被更新）
END_VAR
VAR
    i : INT;
    rAcc : REAL;
END_VAR
    FC_MovingAvgStepReal := 0.0;
    IF (iWinSize >= 1) AND (iWinSize <= 32) THEN
        IF iWriteIdx < 0 THEN
            iWriteIdx := 0;
        END_IF;
        IF iWriteIdx >= iWinSize THEN
            iWriteIdx := 0;
        END_IF;
        aWin[iWriteIdx] := rNewVal;
        iWriteIdx := iWriteIdx + 1;
        IF iWriteIdx >= iWinSize THEN
            iWriteIdx := 0;
        END_IF;
        IF iCount < iWinSize THEN
            iCount := iCount + 1;
        END_IF;
        rAcc := 0.0;
        FOR i := 0 TO iCount - 1 DO
            rAcc := rAcc + aWin[i];
        END_FOR;
        FC_MovingAvgStepReal := rAcc / INT_TO_REAL(iCount);
    END_IF;
END_FUNCTION
