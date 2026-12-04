(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BacnetPriorityArrayArbitrate
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·BACnet 优先级数组
 * 功能 (Function)       :
 *   BACnet 优先级数组仲裁：1 级最高、16 级最低，取"编号最小且非空"槽位的值；
 *   全空则取 relinquish default。槽位是"空"而不是 0——把空当 0 参与仲裁，
 *   会让本该跟随默认值的点被强制写成 0，是最典型的一类写错。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ASHRAE 135-2020 第 12.31 节
 *                         （priority-array、relinquish-default 与写入优先级语义）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 REAL
 * 接口约定 (Contract)   : 空槽用 aValid=FALSE 表示，不用 NaN 或哨兵值
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   aPri[1..16] : 16 级写入值，下标即优先级（1 最高）
//   aValid[1..16] : 该级是否有写入（FALSE = 空槽）
//   rDefault : relinquish default 值
// 计算口径 / formula: 从 16 往 1 扫，最后一个非空槽即胜者（等价于取最小级号）
// 调用示例 / usage:
//   bOk := FC_DL_BacnetPriorityArrayArbitrate(aPri := aP, aValid := aV,
//           rDefault := 22.5, rEffective => rOut, nLevel => nLv,
//           bRelinquish => bDef);
// 扫描周期 / 任一级写入变化时调用（事件触发）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_BacnetPriorityArrayArbitrate : BOOL
VAR_INPUT
    aPri     : ARRAY[1..16] OF REAL;   // 各级写入值
    aValid   : ARRAY[1..16] OF BOOL;   // 各级是否非空
    rDefault : REAL;                   // relinquish default
END_VAR
VAR_OUTPUT
    rEffective  : REAL;   // 生效值
    nLevel      : INT;    // 生效级号 [0..16]，0 表示用默认值
    bRelinquish : BOOL;   // 全部为空，采用默认值
    nActiveCnt  : INT;    // 非空级数
END_VAR
VAR
    i     : INT;
    nIdx  : INT;
    bFound: BOOL;
END_VAR

// 段 1｜预置
rEffective := rDefault;
nLevel := 0;
bRelinquish := TRUE;
nActiveCnt := 0;

// 段 2｜统计非空级数
FOR i := 1 TO 16 DO
    IF aValid[i] THEN
        nActiveCnt := nActiveCnt + 1;
    END_IF;
END_FOR;

// 段 3｜从低优先级往高扫，最后一个命中的即最高优先级
IF nActiveCnt > 0 THEN
    bFound := FALSE;
    FOR i := 1 TO 16 DO
        nIdx := 17 - i;                 // 16,15,...,1
        IF aValid[nIdx] THEN
            rEffective := aPri[nIdx];
            nLevel := nIdx;
            bFound := TRUE;
        END_IF;
    END_FOR;
    IF bFound THEN
        bRelinquish := FALSE;
    END_IF;
END_IF;
FC_DL_BacnetPriorityArrayArbitrate := TRUE;
END_FUNCTION
