(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HsrFrameSeqTagChk
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   HSR 环网序标（Sequence Tag）重复判定。
 *   按 16 位模运算算序号增量，区分正常递增、重复帧与过期回绕帧，
 *   供冗余接收端做丢弃决策。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62439-3 HSR 序标 16 位回绕与重复丢弃规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 序号 0..65535；窗口 1..32768
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nSeqNew           : DINT ｜ 新到帧序号（0..65535）
// [IN] nSeqLast          : DINT ｜ 已接受序号
// [IN] nWindow           : DINT ｜ 接受窗口
// [OUT] nDelta            : DINT ｜ 模增量
// [OUT] bDuplicate        : BOOL ｜ 判为重复
// [OUT] bWrapped          : BOOL ｜ 发生回绕
// 计算口径 / formula: d=(new-last+65536) MOD 65536；d=0 或 d>32768 判重复
// 调用示例 / usage:
//   bDup := FC_DL_HsrFrameSeqTagChk(DINT#500, DINT#499, DINT#1024, nD, bWr);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_HsrFrameSeqTagChk : BOOL
VAR_INPUT
        nSeqNew  : DINT;  // 新序号
        nSeqLast : DINT;  // 已接受序号
        nWindow  : DINT;  // 接受窗口

END_VAR
VAR_OUTPUT
        nDelta     : DINT ;  // 模增量
        bDuplicate : BOOL ;  // 重复
        bWrapped   : BOOL ;  // 回绕

END_VAR
VAR
        nDiff : DINT;  // 有符号差
END_VAR
        nDelta := 0;
        bDuplicate := TRUE;
        bWrapped := FALSE;
        IF (nSeqNew < 0) OR (nSeqNew > 65535) THEN
            FC_DL_HsrFrameSeqTagChk := FALSE;
            RETURN;
        END_IF;
        IF (nSeqLast < 0) OR (nSeqLast > 65535) THEN
            FC_DL_HsrFrameSeqTagChk := FALSE;
            RETURN;
        END_IF;
        IF (nWindow < 1) OR (nWindow > 32768) THEN
            FC_DL_HsrFrameSeqTagChk := FALSE;
            RETURN;
        END_IF;
        (* 先求有符号差，再折成 0..65535 的模增量，避免负数取模 *)
        nDiff := nSeqNew - nSeqLast;
        IF nDiff < 0 THEN
            nDelta := nDiff + 65536;
            bWrapped := TRUE;
        ELSE
            nDelta := nDiff;
        END_IF;
        (* 增量为 0 说明同一帧重复；超过半圈说明是过期旧帧 *)
        IF (nDelta = 0) OR (nDelta > 32768) THEN
            bDuplicate := TRUE;
        ELSIF nDelta <= nWindow THEN
            bDuplicate := FALSE;
        ELSE
            (* 跳号过大：既非重复也非连续，按异常丢弃 *)
            bDuplicate := TRUE;
        END_IF;
        FC_DL_HsrFrameSeqTagChk := NOT bDuplicate;
END_FUNCTION
