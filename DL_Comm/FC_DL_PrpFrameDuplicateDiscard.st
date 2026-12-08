(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrpFrameDuplicateDiscard
 * 类型 (Type)           : FUNCTION : BOOL
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   PRP 双网冗余帧接收决策。
 *   按冗余控制尾（RCT）的 LAN 标识与序号判定：同序号后到者丢弃，
 *   不同序号一律接收，并区分同 LAN 内重复与跨网重复。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 62439-3 PRP 冗余控制尾（RCT：LanId+SeqNr+LsduSize）接收规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : LAN 标识 0..3（0/1 为 A/B 网）；序号 0..65535
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nLanId            : INT ｜ 到达网口标识
// [IN] nSeqNew           : INT ｜ 到达帧序号
// [IN] nLanLast          : INT ｜ 已接受帧的网口
// [IN] nSeqLast          : INT ｜ 已接受帧序号
// [OUT] nDupKind          : INT ｜ 0 非重复 1 跨网重复 2 同网重复
// [OUT] bAccept           : BOOL ｜ 是否接收
// 计算口径 / formula: seq 等同→重复（lan 同则同网重复，否则跨网重复）；seq 不等→接收
// 调用示例 / usage:
//   bAcc := FC_DL_PrpFrameDuplicateDiscard(1, 1024, 0, 1023, nKind);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_PrpFrameDuplicateDiscard : BOOL
VAR_INPUT
        nLanId   : INT ;  // 到达网口
        nSeqNew  : INT ;  // 到达序号
        nLanLast : INT ;  // 已接受网口
        nSeqLast : INT ;  // 已接受序号

END_VAR
VAR_OUTPUT
        nDupKind : INT  ;  // 重复类型
        bAccept  : BOOL ;  // 接收

END_VAR
        nDupKind := 0;
        bAccept := FALSE;
        IF (nLanId < 0) OR (nLanId > 3) THEN
            FC_DL_PrpFrameDuplicateDiscard := FALSE;
            RETURN;
        END_IF;
        IF (nSeqNew < 0) OR (nSeqNew > 65535) THEN
            FC_DL_PrpFrameDuplicateDiscard := FALSE;
            RETURN;
        END_IF;
        IF (nSeqLast < 0) OR (nSeqLast > 65535) THEN
            FC_DL_PrpFrameDuplicateDiscard := FALSE;
            RETURN;
        END_IF;
        (* 序号相同即视为同一 LPDU 的另一份拷贝 *)
        IF nSeqNew = nSeqLast THEN
            IF nLanId = nLanLast THEN
                nDupKind := 2;
            ELSE
                nDupKind := 1;
            END_IF;
            bAccept := FALSE;
        ELSE
            bAccept := TRUE;
        END_IF;
        FC_DL_PrpFrameDuplicateDiscard := bAccept;
END_FUNCTION
