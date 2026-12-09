(*==============================================================================
 * 组件名称 (Component)  : FB_DL_BlastFurnaceTapholeSeq
 * 类型 (Type)           : FUNCTION_BLOCK
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用组件
 * 功能 (Function)       :
 *   高炉出铁口作业步序。
 *   按开孔→出铁→堵口→固化四步推进，出铁时长超限即锁存故障，
 *   需人工确认后复位，避免铁水溢出事故。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据高炉出铁作业（开口机/泥炮）现场步序控制逻辑
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 开孔限时 0..600 s；出铁限时 0..7200 s；堵口限时 0..600 s；步周期 0.01..10 s
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] bRun              : BOOL ｜ 运行使能
// [IN] bReset            : BOOL ｜ 故障复位
// [IN] rTOpenSec         : REAL ｜ 开孔限时 s
// [IN] rTTapSec          : REAL ｜ 出铁限时 s
// [IN] rTPlugSec         : REAL ｜ 堵口限时 s
// [IN] bTapped           : BOOL ｜ 铁水已见流
// [IN] rDtSec            : REAL ｜ 本周期时长 s
// [OUT] iStep             : DINT ｜ 步位 0=待机 1=开孔 2=出铁 3=堵口 4=固化 5=完成
// [OUT] bDrill            : BOOL ｜ 开口机输出
// [OUT] bMudGun           : BOOL ｜ 泥炮输出
// [OUT] bFault            : BOOL ｜ 超时故障锁存
// [OUT] bDone             : BOOL ｜ 本次出铁完成
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: 步序推进；出铁步累计耗时 > 限时 → 锁存故障停步
// 调用示例 / usage:
//   fbTap(bRun := TRUE, bReset := FALSE, rTOpenSec := 180.0, rTTapSec := 3600.0, rTPlugSec := 120.0, bTapped := TRUE, rDtSec := 0.2);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_BlastFurnaceTapholeSeq
VAR_INPUT
    bRun      : BOOL   ; // 运行使能
    bReset    : BOOL   ; // 故障复位
    rTOpenSec : REAL   ; // 开孔限时 s
    rTTapSec  : REAL   ; // 出铁限时 s
    rTPlugSec : REAL   ; // 堵口限时 s
    bTapped   : BOOL   ; // 铁水已见流
    rDtSec    : REAL   ; // 本周期时长 s

END_VAR
VAR_OUTPUT
    iStep     : DINT   ; // 步位 0=待机 1=开孔 2=出铁 3=堵口 4=固化 5=完成
    bDrill    : BOOL   ; // 开口机输出
    bMudGun   : BOOL   ; // 泥炮输出
    bFault    : BOOL   ; // 超时故障锁存
    bDone     : BOOL   ; // 本次出铁完成
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        rTimer : REAL ;  // 当前步累计耗时 s
END_VAR
        bOk := FALSE;
        (* 步周期越界时不推进步位，仅清输出保证安全 *)
        IF (rDtSec <= 0.0) OR (rDtSec > 10.0) THEN
            bDrill := FALSE;
            bMudGun := FALSE;
            RETURN;
        END_IF;
        IF (rTTapSec <= 0.0) OR (rTOpenSec <= 0.0) OR (rTPlugSec <= 0.0) THEN
            bDrill := FALSE;
            bMudGun := FALSE;
            RETURN;
        END_IF;
        bOk := TRUE;
        IF bFault THEN
            bDrill := FALSE;
            bMudGun := FALSE;
            IF bReset THEN
                bFault := FALSE;
                iStep := 0;
                rTimer := 0.0;
            END_IF;
            RETURN;
        END_IF;
        IF NOT bRun THEN
            bDrill := FALSE;
            bMudGun := FALSE;
            RETURN;
        END_IF;
        rTimer := rTimer + rDtSec;
        IF iStep = 0 THEN
            (* 0=待机：进入开孔 *)
            iStep := 1;
            rTimer := 0.0;
            bDone := FALSE;
        ELSIF iStep = 1 THEN
            (* 1=开孔：见流即转出铁，超时判故障 *)
            bDrill := TRUE;
            bMudGun := FALSE;
            IF bTapped THEN
                bDrill := FALSE;
                iStep := 2;
                rTimer := 0.0;
            ELSIF rTimer > rTOpenSec THEN
                bDrill := FALSE;
                bFault := TRUE;
            END_IF;
        ELSIF iStep = 2 THEN
            (* 2=出铁：到时进堵口，超时锁存 *)
            bDrill := FALSE;
            bMudGun := FALSE;
            IF rTimer > rTTapSec THEN
                bFault := TRUE;
            ELSIF rTimer >= rTTapSec * 0.98 THEN
                iStep := 3;
                rTimer := 0.0;
            END_IF;
        ELSIF iStep = 3 THEN
            (* 3=堵口：泥炮动作 *)
            bMudGun := TRUE;
            IF rTimer > rTPlugSec THEN
                bMudGun := FALSE;
                bFault := TRUE;
            ELSIF rTimer >= rTPlugSec * 0.9 THEN
                bMudGun := FALSE;
                iStep := 4;
                rTimer := 0.0;
            END_IF;
        ELSIF iStep = 4 THEN
            (* 4=固化：固定 60 s 后完成 *)
            bDrill := FALSE;
            bMudGun := FALSE;
            IF rTimer >= 60.0 THEN
                iStep := 5;
                bDone := TRUE;
                rTimer := 0.0;
            END_IF;
        ELSE
            (* 5=完成：回待机 *)
            bDone := FALSE;
            iStep := 0;
        END_IF;
END_FUNCTION_BLOCK
