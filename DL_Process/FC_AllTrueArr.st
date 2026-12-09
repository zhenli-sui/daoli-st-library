(*==============================================================================
 * 组件名称 (Component)  : FC_AllTrueArr
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B3 控制·运动·顺序控制
 * 功能 (Function)       :
 *   判断数组前 iLen 项是否全真；长度越界返回 FALSE（拒绝不确定结果）。iLen=0 时返回 TRUE（空集全真）。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aBools         : ARRAY[0..31] OF BOOL   布尔数组
//   iLen           : INT                    有效长度 0..32
// 计算口径 / formula: 前 iLen 项全真；长度越界返回 FALSE
// 调用示例 / usage:
//   bOk := FC_AllTrueArr(aBools, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_AllTrueArr : BOOL
VAR_INPUT
    iLen : INT;   // 有效长度 0..32
END_VAR
VAR_IN_OUT
    aBools : ARRAY[0..31] OF BOOL;   // 布尔数组
END_VAR
VAR
    bAll : BOOL;
    i : INT;
END_VAR
    IF (iLen < 0) OR (iLen > 32) THEN
        FC_AllTrueArr := FALSE;
    ELSE
        bAll := TRUE;
        FOR i := 0 TO iLen - 1 DO
            IF NOT aBools[i] THEN
                bAll := FALSE;
            END_IF;
        END_FOR;
        FC_AllTrueArr := bAll;
    END_IF;
END_FUNCTION
