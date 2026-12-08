(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LogPickPathLengthCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   拣选路径长度估算（S 形遍历，按巷道数与列数）。
 *   S 形路线：沿巷道走到头再折返，总长 = 巷道数×巷长 + 横向穿越×(列数−1)。
 *   这是波次拣选最常用的基准路线，实际最优（TSP）只会更短，故本值可作上界。
 *   输出路径长度与按行走速度折算的作业时间，供波次排程估算工时。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据仓储拣选 S 形（traversal）路径策略与行走时间估算惯例
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 巷道 1..200；巷长 1..200 m；列 1..500；速度 0.2..3 m/s
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nAisles            : INT    ｜ 巷道数
// [IN  ] rAisleLenM         : REAL   ｜ 单巷长度 m
// [IN  ] nBays              : INT    ｜ 列数（横向货位段数）
// [IN  ] rBayPitchM         : REAL   ｜ 列间距 m
// [IN  ] rSpeedMps          : REAL   ｜ 行走速度 m/s
// [OUT ] rPathM             : REAL   ｜ 路径总长 m
// [OUT ] rWalkMin           : REAL   ｜ 行走时间 min
// [OUT ] bOk                : BOOL   ｜ 参数合法
// 计算口径 / formula: long = aisles*aislelen；cross = (bays-1)*pitch；t = path/speed/60
// 调用示例 / usage:
//   bOk := FC_DL_LogPickPathLengthCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每批次/每工单调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_LogPickPathLengthCalc : BOOL
VAR_INPUT
    nAisles        : INT    ;  // 巷道数
    rAisleLenM     : REAL   ;  // 单巷长度 m
    nBays          : INT    ;  // 列数（横向货位段数）
    rBayPitchM     : REAL   ;  // 列间距 m
    rSpeedMps      : REAL   ;  // 行走速度 m/s

END_VAR
VAR_OUTPUT
    rPathM         : REAL   ;  // 路径总长 m
    rWalkMin       : REAL   ;  // 行走时间 min
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    rLong          : REAL   ;  // 纵向长度
    rCross         : REAL   ;  // 横向长度
END_VAR
VAR CONSTANT
    DL_SEC_MIN           : REAL   := 60.0       ;  // 每分钟秒数
    DL_MAX_AISLES        : INT    := 200        ;  // 巷道数上限

END_VAR
    bOk := FALSE;
    rPathM := 0.0;
    rWalkMin := 0.0;

    IF (nAisles < 1) OR (nAisles > DL_MAX_AISLES) THEN
        RETURN;
    END_IF;
    IF (rAisleLenM <= 0.0) OR (rAisleLenM > 200.0) THEN
        RETURN;
    END_IF;
    IF (nBays < 1) OR (nBays > 500) THEN
        RETURN;
    END_IF;
    IF (rSpeedMps < 0.2) OR (rSpeedMps > 3.0) THEN
        RETURN;
    END_IF;

    // 纵向：每个巷道走满一次（S 形往返已在巷长中计）
    rLong := INT_TO_REAL(nAisles) * rAisleLenM;

    // 横向：列间穿越 (bays-1) 次
    rCross := INT_TO_REAL(nBays - 1) * rBayPitchM;

    rPathM := rLong + rCross;
    rWalkMin := rPathM / rSpeedMps / DL_SEC_MIN;

    bOk := TRUE;
    FC_DL_LogPickPathLengthCalc := bOk;
END_FUNCTION
