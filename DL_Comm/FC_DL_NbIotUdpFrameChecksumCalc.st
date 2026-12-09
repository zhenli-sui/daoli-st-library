(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NbIotUdpFrameChecksumCalc
 * 类型 (Type)           : FUNCTION : DINT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   NB-IoT 上行 UDP 载荷校验和计算。
 *   按 16 位反码求和规则累加载荷字节，
 *   返回可直接填入 UDP 校验和字段的值。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 RFC 768 UDP 校验和 16 位反码求和（奇数字节补零）规则
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 载荷字节数组长度 1..64
 * 轮次 (Round)          : MIXED-R167 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] byPayload         : ARRAY[0..63] OF BYTE ｜ 载荷字节数组
// [IN] iLen              : DINT ｜ 载荷长度
// [OUT] iChecksum         : DINT ｜ 16 位校验和
// [OUT] bOk               : BOOL ｜ 参数合法
// 计算口径 / formula: sum=Σ(word)；fold 两次；取反
// 调用示例 / usage:
//   iCk := FC_DL_NbIotUdpFrameChecksumCalc(byBuf, 8, bOk);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_NbIotUdpFrameChecksumCalc : DINT
VAR_INPUT
    byPayload : ARRAY[0..63] OF BYTE; // 载荷字节数组
    iLen      : DINT   ; // 载荷长度

END_VAR
VAR_OUTPUT
    iChecksum : DINT   ; // 16 位校验和
    bOk       : BOOL   ; // 参数合法

END_VAR
VAR
        iSum : DINT ;   // 累加和
        iWord : DINT ;  // 当前 16 位字
        i : DINT ;      // 循环下标
END_VAR
        iChecksum := 0;
        bOk := FALSE;
        IF (iLen <= 0) OR (iLen > 64) THEN
            RETURN;
        END_IF;
        iSum := 0;
        FOR i := 0 TO iLen - 1 DO
            (* 偶数字节做高 8 位，奇数字节做低 8 位 *)
            IF (i - (i / 2) * 2) = 0 THEN
                iWord := BYTE_TO_DINT(byPayload[i]) * 256;
                IF (i + 1) <= (iLen - 1) THEN
                    iWord := iWord + BYTE_TO_DINT(byPayload[i + 1]);
                END_IF;
                iSum := iSum + iWord;
            END_IF;
        END_FOR;
        (* 进位折叠两次，保证结果落在 16 位 *)
        iSum := (iSum / 65536) + (iSum - (iSum / 65536) * 65536);
        iSum := (iSum / 65536) + (iSum - (iSum / 65536) * 65536);
        (* 取反后按 16 位截断，全零时按规范回填 0xFFFF *)
        iChecksum := 65535 - iSum;
        IF iChecksum < 0 THEN
            iChecksum := 0;
        END_IF;
        IF iChecksum = 0 THEN
            iChecksum := 65535;
        END_IF;
        bOk := TRUE;
        FC_DL_NbIotUdpFrameChecksumCalc := iChecksum;
END_FUNCTION
