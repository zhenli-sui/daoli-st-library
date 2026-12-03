(*==============================================================================
 * 组件名称 (Component)  : FB_DL_MultiSpindleTightenSeq
 * 类型 (Type)           : FB（带状态：多轴拧紧结果判定与重试）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车总装
 * 功能 (Function)       : 多轴拧紧机的"整组判定"。现场最容易出错的地方不是单个轴，
 *                         而是"组"：一组 6 个螺栓必须全部 OK 才算这一工位 OK，任何
 *                         一轴 NOK 整组重试，重试时**只重拧 NOK 的轴**——重拧已合格
 *                         的轴会把它拧过头。三个要点：① 结果码不是只有 OK/NOK：
 *                         还有"浮起"（扭矩到但角度不足，说明没拧到件）与"滑牙"
 *                         （角度巨大但扭矩不涨），两者处置不同；② 重试次数到上限必须
 *                         停线报警，不能无限重试；③ 组判定顺序要与工艺卡一致，本件
 *                         按轴号顺序输出首个 NOK 轴号，便于定位。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据多轴拧紧机分组判定与"仅重拧
 *                         NOK 轴"的工艺要求独立实现；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500 直接可用。
 * 接口约定 (Contract)   : aResultCode 每轴一格：0 未拧 1 OK 2 浮起 3 滑牙 4 超时；
 *                         bCycleDone 为一组结束脉冲。重试请求 bRetry 只对本组有效，
 *                         由上层把它映射到对应轴的启动位。
 * 轮次 (Round)          : AUTHOR-R130 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] bEnable     : BOOL ｜ 使能
// [IN   ] bCycleDone  : BOOL ｜ 一组拧紧结束脉冲
// [IN   ] aResultCode : ARRAY[0..7] OF INT ｜ 各轴结果码
// [IN   ] nAxisCount  : INT  ｜ 轴数 1..8
// [IN   ] nMaxRetry   : INT  ｜ 允许重试次数
// [IN   ] bAck        : BOOL ｜ 班组长确认（清报警）
// [OUT  ] bGroupOk    : BOOL ｜ 整组合格
// [OUT  ] bGroupNok   : BOOL ｜ 整组不合格（锁存到确认）
// [OUT  ] bRetry      : BOOL ｜ 请求重试本组
// [OUT  ] nFirstNokAxis : INT ｜ 首个 NOK 轴号（1 起，0 表示无）
// [OUT  ] nOkCount    : INT  ｜ 本组合格轴数
// [OUT  ] nRetryCount : INT  ｜ 已重试次数
// [OUT  ] bRetryExhausted : BOOL ｜ 重试到限，须停线
// [OUT  ] nAlarmCode  : INT  ｜ 1 浮起 2 滑牙 3 超时 4 重试到限
// 调用示例 / usage: fbTight(bEnable := TRUE, bCycleDone := bDone, aResultCode := aCode,
//   nAxisCount := 6, nMaxRetry := 2, bAck := bAckBtn);
//   IF fbTight.bRetry THEN 只启动 aResultCode<>1 的轴 END_IF
// 扫描周期 / scan:  结果到达时调用（事件驱动），内部无定时器
// 运行环境 / env:   IEC 61131-3 标准 ST；CASE + ELSE 全覆盖
// 测试状态 / test:  待执行（仅过静态编译闸，未做运行期验证）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_MultiSpindleTightenSeq
VAR_INPUT
    bEnable     : BOOL;
    bCycleDone  : BOOL;
    aResultCode : ARRAY[0..7] OF INT;
    nAxisCount  : INT := 4;
    nMaxRetry   : INT := 2;
    bAck        : BOOL;
END_VAR
VAR_OUTPUT
    bGroupOk        : BOOL;
    bGroupNok       : BOOL;
    bRetry          : BOOL;
    nFirstNokAxis   : INT;
    nOkCount        : INT;
    nRetryCount     : INT;
    bRetryExhausted : BOOL;
    nAlarmCode      : INT;
END_VAR
VAR
    i          : INT;
    nCode      : INT;
    nOk        : INT;
    nFirstNok  : INT;
    nAlarm     : INT;
    bDonePrev  : BOOL;
END_VAR

IF NOT bEnable THEN
    bDonePrev := bCycleDone;
    RETURN;
END_IF;

// 确认清报警
IF bAck THEN
    bGroupNok := FALSE;
    bRetryExhausted := FALSE;
    nAlarmCode := 0;
    nRetryCount := 0;
END_IF;

IF bCycleDone AND NOT bDonePrev THEN
    IF (nAxisCount < 1) OR (nAxisCount > 8) THEN
        bGroupNok := TRUE;
        nAlarmCode := 4;
    ELSE
        nOk := 0;
        nFirstNok := 0;
        nAlarm := 0;
        FOR i := 0 TO nAxisCount - 1 DO
            nCode := aResultCode[i];
            CASE nCode OF
            1:
                nOk := nOk + 1;
            2:
                IF nFirstNok = 0 THEN
                    nFirstNok := i + 1;
                    nAlarm := 1;      // 浮起：扭矩到但角度不足，最可能是漏件
                END_IF;
            3:
                IF nFirstNok = 0 THEN
                    nFirstNok := i + 1;
                    nAlarm := 2;      // 滑牙：角度巨大而扭矩不涨
                END_IF;
            4:
                IF nFirstNok = 0 THEN
                    nFirstNok := i + 1;
                    nAlarm := 3;      // 超时
                END_IF;
            0:
                IF nFirstNok = 0 THEN
                    nFirstNok := i + 1;
                    nAlarm := 3;      // 未返回结果，按超时处理
                END_IF;
            ELSE
                IF nFirstNok = 0 THEN
                    nFirstNok := i + 1;
                    nAlarm := 3;
                END_IF;
            END_CASE;
        END_FOR;

        nOkCount := nOk;
        nFirstNokAxis := nFirstNok;
        nAlarmCode := nAlarm;

        IF nFirstNok = 0 THEN
            bGroupOk := TRUE;
            bGroupNok := FALSE;
            bRetry := FALSE;
            nRetryCount := 0;
        ELSE
            bGroupOk := FALSE;
            bGroupNok := TRUE;
            IF nRetryCount < nMaxRetry THEN
                bRetry := TRUE;
                nRetryCount := nRetryCount + 1;
            ELSE
                bRetry := FALSE;
                bRetryExhausted := TRUE;
                nAlarmCode := 4;      // 重试到限：停线，交人工
            END_IF;
        END_IF;
    END_IF;
END_IF;

bDonePrev := bCycleDone;
END_FUNCTION_BLOCK
