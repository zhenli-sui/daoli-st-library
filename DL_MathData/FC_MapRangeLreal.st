(*==============================================================================
 * 组件名称 (Component)  : FC_MapRangeLreal
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_MathData ｜ 桶 B2 数学·工程计算·信号处理
 * 功能 (Function)       :
 *   双精度区间线性映射/标定（如 4..20mA 转工程量）；输入区间退化返回输出下限。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R169-CLIBS（对照 C 标准库语义，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 LREAL
 * 轮次 (Round)          : R169-CLIBS ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   lrVal          : LREAL                  输入值
//   lrInMin        : LREAL                  输入下限
//   lrInMax        : LREAL                  输入上限
//   lrOutMin       : LREAL                  输出下限
//   lrOutMax       : LREAL                  输出上限
//   bClamp         : BOOL                   TRUE=输出钳位到输出区间
// 计算口径 / formula: MAP = outMin + (v-inMin)*(outMax-outMin)/(inMax-inMin)
// 调用示例 / usage:
//   rRet := FC_MapRangeLreal(1.0, 1.0, 1.0, 1.0, 1.0, TRUE);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_MapRangeLreal : LREAL
VAR_INPUT
    lrVal : LREAL;   // 输入值
    lrInMin : LREAL;   // 输入下限
    lrInMax : LREAL;   // 输入上限
    lrOutMin : LREAL;   // 输出下限
    lrOutMax : LREAL;   // 输出上限
    bClamp : BOOL;   // TRUE=输出钳位到输出区间
END_VAR
    IF ABS(lrInMax - lrInMin) < 1.0E-9 THEN
        FC_MapRangeLreal := lrOutMin;
    ELSE
        FC_MapRangeLreal := lrOutMin + (lrVal - lrInMin) * (lrOutMax - lrOutMin)
            / (lrInMax - lrInMin);
        IF bClamp THEN
            IF FC_MapRangeLreal < lrOutMin THEN
                FC_MapRangeLreal := lrOutMin;
            ELSIF FC_MapRangeLreal > lrOutMax THEN
                FC_MapRangeLreal := lrOutMax;
            END_IF;
        END_IF;
    END_IF;
END_FUNCTION
