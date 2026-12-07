(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ModbusFuncCodeClassify
 * 类型 (Type)           : FC（纯函数，无内部状态）
 * 目录 (Category)       : DL_MathData
 * 功能 (Function)       : Modbus 功能码合法性判定与工程分类。把 1 字节功能码归入
 *                         「位读 / 寄存器读 / 位写 / 寄存器写 / 文件记录 / 诊断 / 厂商
 *                         自定义」七类，供上层轮询调度、应答长度推算、异常分级复用。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 Modbus Application Protocol
 *                         Specification V1.1b3 第 5~6 章「Public Function Codes」与
 *                         第 7 章「Exception Responses」的分类口径；未复制任何源码行。
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop / 西门子 S7-1500
 *                         直接可用；只用 BYTE 比较与整数赋值，零厂商方言。
 * 接口约定 (Contract)   : 返回分类码 0..7；0 = 非法功能码（bValid=FALSE）。本函数只做
 *                         分类，不判断从站是否真的支持该功能码（那是应答异常码的事）。
 * 轮次 (Round)          : AUTHOR-R122 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference
// [IN   ] nFc     : BYTE ｜ 待判定的功能码原始字节（0..255，按无符号处理）
// [OUT  ] bValid  : BOOL ｜ TRUE = 落在公开功能码集合内；FALSE = 未定义/保留
// [RET  ] 分类码  : INT  ｜ 1 位读 2 寄存器读 3 位写 4 寄存器写 5 文件记录 6 诊断 7 厂商 0 非法
// 判定依据 / basis: 0x01/0x02 位读；0x03/0x04 寄存器读；0x05/0x0F 位写；0x06/0x10 寄存器写；
//   0x14/0x15/0x17/0x18 文件记录；0x07/0x08/0x0B/0x0C/0x11 诊断与状态；0x41~0x48 厂商自定义
// 调用示例 / usage: r := FC_DL_ModbusFuncCodeClassify(nFc := 16#03, bValid => bOk);
//   返回 2 表示寄存器读；bValid 由调用后读取，不作实参
// 扫描周期 / scan:  FUNCTION 无内部状态，可在任意扫描按需调用，不跨周期保持
// 运行环境 / env:   IEC 61131-3 标准 ST；CODESYS / TwinCAT / 汇川 / S7-1500 移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本件仅通过静态编译闸，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ModbusFuncCodeClassify : INT
VAR_INPUT
    nFc : BYTE;
END_VAR
VAR_OUTPUT
    bValid : BOOL;
END_VAR

FC_DL_ModbusFuncCodeClassify := 0;
bValid := FALSE;

CASE nFc OF
    16#01, 16#02:
        FC_DL_ModbusFuncCodeClassify := 1;      (* 位读：读线圈 / 读离散输入 *)
        bValid := TRUE;
    16#03, 16#04:
        FC_DL_ModbusFuncCodeClassify := 2;      (* 寄存器读：保持 / 输入寄存器 *)
        bValid := TRUE;
    16#05, 16#0F:
        FC_DL_ModbusFuncCodeClassify := 3;      (* 位写：写单线圈 / 写多线圈 *)
        bValid := TRUE;
    16#06, 16#10:
        FC_DL_ModbusFuncCodeClassify := 4;      (* 寄存器写：写单 / 写多寄存器 *)
        bValid := TRUE;
    16#14, 16#15, 16#17, 16#18:
        FC_DL_ModbusFuncCodeClassify := 5;      (* 文件记录读写 *)
        bValid := TRUE;
    16#07, 16#08, 16#0B, 16#0C, 16#11:
        FC_DL_ModbusFuncCodeClassify := 6;      (* 诊断、事件计数、通信事件日志、从站标识 *)
        bValid := TRUE;
    16#41, 16#42, 16#43, 16#44, 16#45, 16#46, 16#47, 16#48:
        FC_DL_ModbusFuncCodeClassify := 7;      (* 厂商自定义 65..72 *)
        bValid := TRUE;
ELSE
    ;                                            (* 保留/未定义：保持 0 与 bValid=FALSE *)
END_CASE;

END_FUNCTION
