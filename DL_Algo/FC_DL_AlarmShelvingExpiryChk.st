(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmShelvingExpiryChk
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Algo ｜ 桶 B5 报警·诊断·维护
 * 功能 (Function)       :
 *   报警搁置（shelving）到期与复核判定。
 *   按已搁置时长与允许上限算剩余比例，超过复核阈值提示人工复核，
 *   超时则必须恢复投运，防止长期屏蔽掩盖故障。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA 18.2 报警搁置管理（时限 + 复核点）与 EEMUA 191 实践
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 已搁置 0..100000 min；上限 1..10080 min；复核阈值 50..99 %
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nShelvedMin       : INT ｜ 已搁置时长 min
// [IN] nMaxShelveMin     : INT ｜ 允许搁置上限 min
// [IN] rReviewPct        : REAL ｜ 复核阈值 %
// [OUT] rRemainPct        : REAL ｜ 剩余额度 %
// [OUT] bExpired          : BOOL ｜ 已到期
// [OUT] bNeedReview       : BOOL ｜ 需复核
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: remain=(1-shelved/max)*100；remain<=0 到期；remain<=(100-review) 需复核
// 调用示例 / usage:
//   nState := FC_DL_AlarmShelvingExpiryChk(90, 240, 80.0, rRem, bExp, bRev, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AlarmShelvingExpiryChk : INT
VAR_INPUT
        nShelvedMin  : INT  ;  // 已搁置 min
        nMaxShelveMin: INT  ;  // 上限 min
        rReviewPct   : REAL ;  // 复核阈值 %

END_VAR
VAR_OUTPUT
        rRemainPct : REAL ;  // 剩余 %
        bExpired   : BOOL ;  // 到期
        bNeedReview: BOOL ;  // 需复核
        bOk        : BOOL ;  // 参数合法

END_VAR
        rRemainPct := 0.0;
        bExpired := FALSE;
        bNeedReview := FALSE;
        bOk := FALSE;
        IF (nShelvedMin < 0) OR (nMaxShelveMin <= 0) THEN
            FC_DL_AlarmShelvingExpiryChk := 0;
            RETURN;
        END_IF;
        IF (rReviewPct < 50.0) OR (rReviewPct > 99.0) THEN
            FC_DL_AlarmShelvingExpiryChk := 0;
            RETURN;
        END_IF;
        rRemainPct := (1.0 - INT_TO_REAL(nShelvedMin) / INT_TO_REAL(nMaxShelveMin)) * 100.0;
        IF rRemainPct <= 0.0 THEN
            rRemainPct := 0.0;
            bExpired := TRUE;
            bNeedReview := TRUE;
        ELSIF rRemainPct <= (100.0 - rReviewPct) THEN
            (* 已用掉复核阈值以上额度，进入复核区 *)
            bNeedReview := TRUE;
        END_IF;
        bOk := TRUE;
        IF bExpired THEN
            FC_DL_AlarmShelvingExpiryChk := 2;
        ELSIF bNeedReview THEN
            FC_DL_AlarmShelvingExpiryChk := 1;
        ELSE
            FC_DL_AlarmShelvingExpiryChk := 0;
        END_IF;
END_FUNCTION
