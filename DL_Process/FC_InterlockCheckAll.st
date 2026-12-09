(*==============================================================================
 * 组件名称 (Component)  : FC_InterlockCheckAll
 * 类型 (Type)           : FUNCTION
 * 目录 (Category)       : DL_Process ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   批量互锁条件与检查；数量越界返回 FALSE（安全侧：拒绝放行）。iCount=0 返回 TRUE。
 * 溯源 (Origin)         : 道莅自研 · clean-room · R170-PLCFIELD（面向工控 PLC 现场场景清单，独立实现）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；无指针、无动态内存、无递归
 * 接口约定 (Contract)   : 纯函数 · 显式入参 · 定长边界 · 无全局状态 · 返回 BOOL
 * 轮次 (Round)          : R170-PLCFIELD ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aConds         : ARRAY[0..15] OF BOOL   互锁条件数组
//   iCount         : INT                    有效条件数 0..16
// 计算口径 / formula: 前 iCount 项全真才允许；数量越界返回 FALSE
// 调用示例 / usage:
//   bOk := FC_InterlockCheckAll(aConds, 1);
// 扫描周期 / scan:  纯函数无内部状态；可每周期调用，数组件注意 iLen 边界
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址、零外部依赖；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件无状态、无副作用（VAR_IN_OUT 数组件除外，调用方须保证 iLen 不越界）
// ---------------------------------------------------------------------------
FUNCTION FC_InterlockCheckAll : BOOL
VAR_INPUT
    iCount : INT;   // 有效条件数 0..16
END_VAR
VAR_IN_OUT
    aConds : ARRAY[0..15] OF BOOL;   // 互锁条件数组
END_VAR
VAR
    bAll : BOOL;
    i : INT;
END_VAR
    IF (iCount < 0) OR (iCount > 16) THEN
        FC_InterlockCheckAll := FALSE;
    ELSE
        bAll := TRUE;
        FOR i := 0 TO iCount - 1 DO
            IF NOT aConds[i] THEN
                bAll := FALSE;
            END_IF;
        END_FOR;
        FC_InterlockCheckAll := bAll;
    END_IF;
END_FUNCTION
