(*==============================================================================
 * 组件名称 (Component)  : FC_AlphaFilterStepReal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   一阶低通滤波单步计算；系数越界时钳位到端值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 REAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   rInput         : REAL                   当前输入
//   rPrevOut       : REAL                   上周期输出
//   rAlpha         : REAL                   滤波系数 0..1
// 计算口径 / formula: ALPHA = a*x + (1-a)*y_prev，a 钳位至 [0,1]
// 调用示例 / usage:
//   rRet := FC_AlphaFilterStepReal(1.0, 1.0, 1.0);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AlphaFilterStepReal : REAL
VAR_INPUT
    rInput : REAL;   // 当前输入
    rPrevOut : REAL;   // 上周期输出
    rAlpha : REAL;   // 滤波系数 0..1
END_VAR
    IF rAlpha <= 0.0 THEN
        FC_AlphaFilterStepReal := rPrevOut;
    ELSIF rAlpha >= 1.0 THEN
        FC_AlphaFilterStepReal := rInput;
    ELSE
        FC_AlphaFilterStepReal := rAlpha * rInput + (1.0 - rAlpha) * rPrevOut;
    END_IF;
END_FUNCTION
