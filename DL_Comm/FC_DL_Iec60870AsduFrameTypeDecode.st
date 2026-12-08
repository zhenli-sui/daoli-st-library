(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Iec60870AsduFrameTypeDecode
 * 类型 (Type)           : FUNCTION : INT
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   IEC 60870-5-104 ASDU 类型标识归类。
 *   按类型标识码段判定方向与类别（监视信息、命令、文件传输、系统命令），
 *   并给出是否带时标，供报文分派表路由。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEC 60870-5-101/104 类型标识（TypeID）取值表与语义分段
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : TypeID 1..127；其余判未知
 * 轮次 (Round)          : MIXED-R163 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN] nTypeId           : INT ｜ 类型标识 1..127
// [OUT] nDir              : INT ｜ 0 未知 1 监视 2 命令 3 系统 4 文件
// [OUT] bTimeTag          : BOOL ｜ 是否带时标
// [OUT] bKnown            : BOOL ｜ 已定义类型
// 计算口径 / formula: 1..40 监视；45..64 命令；100..107 系统；120..127 文件
// 调用示例 / usage:
//   nDir := FC_DL_Iec60870AsduFrameTypeDecode(13, bTt, bKnown);
// 扫描周期 / scan:  每批次/每周期调用一次；纯函数，无内部状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// 注释说明 / note:  本件全部常量带 DL_ 前缀，纯离线可编，无 GVL、无物理地址、无外部依赖
// ---------------------------------------------------------------------------
FUNCTION FC_DL_Iec60870AsduFrameTypeDecode : INT
VAR_INPUT
        nTypeId : INT ;  // 类型标识

END_VAR
VAR_OUTPUT
        nDir     : INT  ;  // 方向类别
        bTimeTag : BOOL ;  // 带时标
        bKnown   : BOOL ;  // 已定义

END_VAR
        nDir := 0;
        bTimeTag := FALSE;
        bKnown := FALSE;
        IF (nTypeId < 1) OR (nTypeId > 127) THEN
            FC_DL_Iec60870AsduFrameTypeDecode := 0;
            RETURN;
        END_IF;
        (* 监视方向：单点/双点/归一化/标度化/短浮点测量值 *)
        IF nTypeId <= 40 THEN
            nDir := 1;
            bKnown := TRUE;
            (* 1..21 无时标，30..40 为带时标的对应类型 *)
            bTimeTag := nTypeId >= 30;
        ELSIF (nTypeId >= 45) AND (nTypeId <= 64) THEN
            nDir := 2;
            bKnown := TRUE;
            (* 58..64 为带时标命令 *)
            bTimeTag := nTypeId >= 58;
        ELSIF (nTypeId >= 100) AND (nTypeId <= 107) THEN
            nDir := 3;
            bKnown := TRUE;
        ELSIF (nTypeId >= 120) AND (nTypeId <= 127) THEN
            nDir := 4;
            bKnown := TRUE;
        END_IF;
        FC_DL_Iec60870AsduFrameTypeDecode := nDir;
END_FUNCTION
